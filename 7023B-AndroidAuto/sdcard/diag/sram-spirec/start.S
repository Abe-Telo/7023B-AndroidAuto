.section .text.start, "ax"
.arm
.global flash_entry
flash_entry:
	mrs	r0, cpsr
	orr	r0, r0, #0xc0
	msr	cpsr_c, r0
	ldr	r0, =__bss_start
	ldr	r1, =__bss_end
1:
	cmp	r0, r1
	bcs	2f
	mov	r2, #0
	str	r2, [r0], #4
	b	1b
2:
	bl	do_flash
3:
	b	3b
