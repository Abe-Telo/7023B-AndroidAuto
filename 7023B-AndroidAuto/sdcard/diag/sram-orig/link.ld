OUTPUT_FORMAT("elf32-littlearm")
OUTPUT_ARCH(arm)
ENTRY(load_orig)

SECTIONS
{
	. = 0x3600;
	.text : {
		KEEP(*(.text.start))
		*(.text*)
		*(.rodata*)
		*(.data*)
		*(.bss*)
		*(COMMON)
	}
	_end = .;
	ASSERT(_end <= 0x7000, "loader does not fit after factory boot0")
	/DISCARD/ : {
		*(.note*)
		*(.comment)
		*(.ARM.attributes)
		*(.ARM.exidx*)
		*(.eh_frame*)
	}
}
