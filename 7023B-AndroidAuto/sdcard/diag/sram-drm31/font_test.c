#include <stdio.h>
#include "font.h"

int main(void)
{
	if (font8['0' - 32][0] != 0x3e)
		return 1;
	if (font8[' ' - 32][0] != 0x00)
		return 2;
	if (font8['A' - 32][0] != 0x0c)
		return 3;
	if (font8['8' - 32][0] != 0x1e)
		return 4;
	if (font8['~' - 32][0] != 0x6e)
		return 5;
	puts("ok");
	return 0;
}
