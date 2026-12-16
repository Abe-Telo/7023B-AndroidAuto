OUTPUT_FORMAT("elf32-littlearm")
OUTPUT_ARCH(arm)
ENTRY(stage_main)

SECTIONS
{
	. = 0x80000000;
	.text : {
		KEEP(*(.text.start))
		*(.text*)
		*(.rodata*)
		*(.data*)
	}
	.bss : {
		*(.bss*)
		*(COMMON)
	}
	_stage_end = .;
	ASSERT(_stage_end <= 0x80008000, "second stage exceeds 32 KiB")
	/DISCARD/ : {
		*(.note*)
		*(.comment)
		*(.ARM.attributes)
		*(.ARM.exidx*)
		*(.eh_frame*)
	}
}
