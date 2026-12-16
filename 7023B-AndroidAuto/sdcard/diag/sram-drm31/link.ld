OUTPUT_FORMAT("elf32-littlearm")
OUTPUT_ARCH(arm)
ENTRY(_start)

PHDRS
{
	text PT_LOAD FLAGS(5);
}

SECTIONS
{
	. = 0x00000000;
	.text : {
		KEEP(*(.text.start))
		*(.text*)
		*(.rodata*)
		*(.data*)
	} :text
	.bss : {
		*(.bss*)
		*(COMMON)
	} :text
	_end = .;
	ASSERT(_end <= 0x4000, "SPL does not fit in the 16 KiB boot slot")
	/DISCARD/ : {
		*(.note*)
		*(.comment)
		*(.ARM.attributes)
		*(.ARM.exidx*)
		*(.eh_frame*)
	}
}
