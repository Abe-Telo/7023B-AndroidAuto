OUTPUT_FORMAT("elf32-littlearm")
OUTPUT_ARCH(arm)
ENTRY(flash_entry)

SECTIONS
{
	. = 0x3600;
	.text : {
		KEEP(*(.text.start))
		*(.text*)
		*(.rodata*)
		*(.data*)
	}
	.bss : {
		__bss_start = .;
		*(.bss*)
		*(COMMON)
		__bss_end = .;
	}
	_end = .;
	ASSERT(_end <= 0x6800, "recovery program collides with the boot0 stack")
	/DISCARD/ : {
		*(.note*)
		*(.comment)
		*(.ARM.attributes)
		*(.ARM.exidx*)
		*(.eh_frame*)
	}
}
