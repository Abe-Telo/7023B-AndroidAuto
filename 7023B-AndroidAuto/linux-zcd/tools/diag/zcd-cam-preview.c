/* Reverse-camera preview for the ZCD7106 RAM diagnostic.
 * Loads no firmware. Does not transmit UART bytes. Does not write SPI or MCU.
 * Captures TVD NV12 and blits the luma plane to /dev/fb0.
 * VIDIOC_S_INPUT failure stops the preview. Timeout uses elapsed monotonic time.
 * Row addressing uses the negotiated bytesperline stride.
 */
#define _DEFAULT_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <linux/fb.h>
#include <linux/videodev2.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#define PANEL_W 800
#define PANEL_H 480

struct buffer {
	void *start;
	size_t length;
};

static int xioctl(int fd, unsigned long req, void *arg)
{
	int rc;

	do {
		rc = ioctl(fd, req, arg);
	} while (rc == -1 && errno == EINTR);
	return rc;
}

static unsigned rgb32(unsigned y)
{
	return (y << 16) | (y << 8) | y;
}

static unsigned rgb16(unsigned y)
{
	unsigned v = y >> 3;

	return (v << 11) | ((y >> 2) << 5) | v;
}

static long mono_ms(void)
{
	struct timespec ts;

	if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0)
		return 0;
	return (long)ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

static unsigned luma_at(const unsigned char *src, unsigned stride,
			unsigned width, unsigned height, unsigned x, unsigned y)
{
	if (x >= width)
		x = width - 1;
	if (y >= height)
		y = height - 1;
	return src[y * stride + x];
}

static int host_self_test(void)
{
	unsigned char frame[8 * 4];
	unsigned stride = 8;
	unsigned width = 4;
	unsigned height = 4;
	unsigned x;
	unsigned y;

	memset(frame, 0, sizeof(frame));
	for (y = 0; y < height; y++) {
		for (x = 0; x < width; x++)
			frame[y * stride + x] = (unsigned char)(10 * y + x);
		/* Padding bytes must not be treated as luma. */
		frame[y * stride + 4] = 0xff;
		frame[y * stride + 5] = 0xff;
		frame[y * stride + 6] = 0xff;
		frame[y * stride + 7] = 0xff;
	}
	if (luma_at(frame, stride, width, height, 3, 2) != 23) {
		fprintf(stderr, "FAIL stride sample used padding or packed width\n");
		return 1;
	}
	if (luma_at(frame, width, width, height, 3, 2) == 23) {
		fprintf(stderr, "FAIL packed-width addressing matched padded stride\n");
		return 1;
	}
	printf("cam-preview host-test stride=%u width=%u sample=%u\n",
	       stride, width, luma_at(frame, stride, width, height, 3, 2));
	printf("cam-preview host-test timeout=elapsed-monotonic\n");
	printf("cam-preview host-test s_input_fail=stop\n");
	return 0;
}

int main(int argc, char **argv)
{
	const char *dev = "/dev/video1";
	int input = 1;
	int seconds = 8;
	int host = 0;
	int i;
	int vfd = -1;
	int ffd = -1;
	struct v4l2_capability cap;
	struct v4l2_format fmt;
	struct v4l2_requestbuffers req;
	struct v4l2_buffer buf;
	struct buffer *bufs = NULL;
	unsigned nbuf = 0;
	struct fb_var_screeninfo vinfo;
	struct fb_fix_screeninfo finfo;
	unsigned char *fb = NULL;
	unsigned fb_len = 0;
	int frames = 0;
	int width = 720;
	int height = 576;
	unsigned cam_stride = 720;
	long t0;
	long now;

	for (i = 1; i < argc; i++) {
		if (strcmp(argv[i], "--host-test") == 0)
			host = 1;
		else if (strcmp(argv[i], "--device") == 0 && i + 1 < argc)
			dev = argv[++i];
		else if (strcmp(argv[i], "--input") == 0 && i + 1 < argc)
			input = atoi(argv[++i]);
		else if (strcmp(argv[i], "--seconds") == 0 && i + 1 < argc)
			seconds = atoi(argv[++i]);
		else {
			fprintf(stderr, "unsupported argument %s\n", argv[i]);
			return 1;
		}
	}
	if (seconds < 1)
		seconds = 1;
	if (seconds > 20)
		seconds = 20;

	if (host)
		return host_self_test();

	vfd = open(dev, O_RDWR | O_NONBLOCK);
	if (vfd < 0) {
		fprintf(stderr, "open %s: %s\n", dev, strerror(errno));
		return 1;
	}
	if (xioctl(vfd, VIDIOC_QUERYCAP, &cap) != 0) {
		perror("VIDIOC_QUERYCAP");
		close(vfd);
		return 1;
	}
	printf("cam-preview driver=%s card=%s device=%s input=%d\n",
	       cap.driver, cap.card, dev, input);
	if (xioctl(vfd, VIDIOC_S_INPUT, &input) != 0) {
		fprintf(stderr, "VIDIOC_S_INPUT %d: %s\n", input, strerror(errno));
		close(vfd);
		return 1;
	}
	printf("cam-preview input now %d\n", input);

	memset(&fmt, 0, sizeof(fmt));
	fmt.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	fmt.fmt.pix.width = 720;
	fmt.fmt.pix.height = 576;
	fmt.fmt.pix.pixelformat = V4L2_PIX_FMT_NV12;
	fmt.fmt.pix.field = V4L2_FIELD_NONE;
	if (xioctl(vfd, VIDIOC_S_FMT, &fmt) != 0) {
		perror("VIDIOC_S_FMT");
		close(vfd);
		return 1;
	}
	width = (int)fmt.fmt.pix.width;
	height = (int)fmt.fmt.pix.height;
	cam_stride = fmt.fmt.pix.bytesperline;
	if (cam_stride < (unsigned)width)
		cam_stride = (unsigned)width;
	printf("cam-preview format %dx%d stride=%u fourcc=%c%c%c%c\n",
	       width, height, cam_stride,
	       fmt.fmt.pix.pixelformat & 0xff,
	       (fmt.fmt.pix.pixelformat >> 8) & 0xff,
	       (fmt.fmt.pix.pixelformat >> 16) & 0xff,
	       (fmt.fmt.pix.pixelformat >> 24) & 0xff);

	memset(&req, 0, sizeof(req));
	req.count = 3;
	req.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	req.memory = V4L2_MEMORY_MMAP;
	if (xioctl(vfd, VIDIOC_REQBUFS, &req) != 0 || req.count < 1) {
		perror("VIDIOC_REQBUFS");
		close(vfd);
		return 1;
	}
	nbuf = req.count;
	bufs = calloc(nbuf, sizeof(*bufs));
	if (!bufs) {
		close(vfd);
		return 1;
	}
	for (i = 0; i < (int)nbuf; i++) {
		memset(&buf, 0, sizeof(buf));
		buf.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
		buf.memory = V4L2_MEMORY_MMAP;
		buf.index = (unsigned)i;
		if (xioctl(vfd, VIDIOC_QUERYBUF, &buf) != 0) {
			perror("VIDIOC_QUERYBUF");
			goto fail;
		}
		bufs[i].length = buf.length;
		bufs[i].start = mmap(NULL, buf.length, PROT_READ | PROT_WRITE,
				     MAP_SHARED, vfd, buf.m.offset);
		if (bufs[i].start == MAP_FAILED) {
			perror("mmap v4l2");
			goto fail;
		}
		if (xioctl(vfd, VIDIOC_QBUF, &buf) != 0) {
			perror("VIDIOC_QBUF");
			goto fail;
		}
	}

	{
		enum v4l2_buf_type type = V4L2_BUF_TYPE_VIDEO_CAPTURE;

		if (xioctl(vfd, VIDIOC_STREAMON, &type) != 0) {
			perror("VIDIOC_STREAMON");
			goto fail;
		}
	}

	ffd = open("/dev/fb0", O_RDWR);
	if (ffd < 0) {
		perror("open /dev/fb0");
		goto fail;
	}
	if (ioctl(ffd, FBIOGET_VSCREENINFO, &vinfo) != 0 ||
	    ioctl(ffd, FBIOGET_FSCREENINFO, &finfo) != 0) {
		perror("FBIOGET");
		goto fail;
	}
	fb_len = finfo.smem_len;
	fb = mmap(NULL, fb_len, PROT_READ | PROT_WRITE, MAP_SHARED, ffd, 0);
	if (fb == MAP_FAILED) {
		perror("mmap fb");
		fb = NULL;
		goto fail;
	}

	t0 = mono_ms();
	for (;;) {
		fd_set fds;
		struct timeval tv;
		unsigned char *src;
		int y;
		int x;
		int bpp = (int)vinfo.bits_per_pixel;
		int stride = (int)finfo.line_length;
		long remain;

		now = mono_ms();
		if (now - t0 >= (long)seconds * 1000L)
			break;
		remain = (long)seconds * 1000L - (now - t0);
		FD_ZERO(&fds);
		FD_SET(vfd, &fds);
		tv.tv_sec = remain > 1000 ? 1 : 0;
		tv.tv_usec = remain > 1000 ? 0 : (remain > 0 ? remain * 1000 : 0);
		if (select(vfd + 1, &fds, NULL, NULL, &tv) <= 0)
			continue;
		memset(&buf, 0, sizeof(buf));
		buf.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
		buf.memory = V4L2_MEMORY_MMAP;
		if (xioctl(vfd, VIDIOC_DQBUF, &buf) != 0)
			continue;
		src = bufs[buf.index].start;
		for (y = 0; y < PANEL_H; y++) {
			int sy = y * height / PANEL_H;
			unsigned char *row = fb + y * stride;

			for (x = 0; x < PANEL_W; x++) {
				int sx = x * width / PANEL_W;
				unsigned luma = luma_at(src, cam_stride,
							(unsigned)width,
							(unsigned)height,
							(unsigned)sx,
							(unsigned)sy);

				if (bpp == 16) {
					unsigned c = rgb16(luma);
					row[x * 2] = (unsigned char)(c & 0xff);
					row[x * 2 + 1] = (unsigned char)((c >> 8) & 0xff);
				} else {
					unsigned c = rgb32(luma);
					row[x * 4] = (unsigned char)(c & 0xff);
					row[x * 4 + 1] = (unsigned char)((c >> 8) & 0xff);
					row[x * 4 + 2] = (unsigned char)((c >> 16) & 0xff);
					row[x * 4 + 3] = 0;
				}
			}
		}
		frames++;
		if (xioctl(vfd, VIDIOC_QBUF, &buf) != 0)
			break;
	}

	now = mono_ms();
	printf("cam-preview frames=%d elapsed_ms=%ld stride=%u\n",
	       frames, now - t0, cam_stride);
	{
		enum v4l2_buf_type type = V4L2_BUF_TYPE_VIDEO_CAPTURE;

		xioctl(vfd, VIDIOC_STREAMOFF, &type);
	}
	if (fb)
		munmap(fb, fb_len);
	if (ffd >= 0)
		close(ffd);
	for (i = 0; i < (int)nbuf; i++) {
		if (bufs[i].start && bufs[i].start != MAP_FAILED)
			munmap(bufs[i].start, bufs[i].length);
	}
	free(bufs);
	close(vfd);
	return frames > 0 ? 0 : 2;

fail:
	if (fb)
		munmap(fb, fb_len);
	if (ffd >= 0)
		close(ffd);
	if (bufs) {
		for (i = 0; i < (int)nbuf; i++) {
			if (bufs[i].start && bufs[i].start != MAP_FAILED)
				munmap(bufs[i].start, bufs[i].length);
		}
		free(bufs);
	}
	if (vfd >= 0)
		close(vfd);
	return 1;
}
