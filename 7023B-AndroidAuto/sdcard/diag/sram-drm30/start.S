.section .text.start, "ax"
.arm
.global _start
_start:
	b	spl_entry
	.ascii	"eGON.BT0"
	.word	0
	.word	0
	.byte	'S', 'P', 'L', 2
	.word	0
	.word	0
	.word	0
	.org	0x60

spl_entry:
	ldr	sp, =0x8000
	bl	diag_main
1:
	b	1b
