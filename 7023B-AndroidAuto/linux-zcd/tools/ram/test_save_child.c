/* Host only. Replace the wait call and never enter the diagnostic main. */
#define main diagnostic_main
#define waitpid mock_waitpid
#include "zcd-ram-init.c"
#undef waitpid
#undef main
#include <assert.h>

static int calls, failure, result;

pid_t mock_waitpid(pid_t pid, int *status, int options)
{
	assert(pid == 123 && options == 0);
	calls++;
	if (failure) {
		errno = failure;
		failure = 0;
		return -1;
	}
	*status = result;
	return pid;
}

int main(void)
{
	errno = EAGAIN;
	assert(save_child_error(-1) == EAGAIN && calls == 0);
	failure = ECHILD;
	assert(save_child_error(123) == ECHILD);
	failure = EINTR;
	assert(save_child_error(123) == 0 && calls == 3);
	result = 127 << 8;
	assert(save_child_error(123) == EIO);
	result = 9;
	assert(save_child_error(123) == EIO);
	result = 0;
	assert(save_child_error(123) == 0);
	puts("save child checks passed");
	return 0;
}
