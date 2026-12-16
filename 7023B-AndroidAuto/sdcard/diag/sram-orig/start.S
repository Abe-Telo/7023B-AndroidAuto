.section .text.start, "ax"
.arm
.global load_orig
load_orig:
	push	{r4-r11, lr}
	bl	do_load
	pop	{r4-r11, lr}
	bx	lr
