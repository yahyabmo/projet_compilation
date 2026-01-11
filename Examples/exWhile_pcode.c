// PCode Header
#include "PCode.h"

void pcode_main();
void init_glob_var();

int main() {
init_glob_var();
pcode_main();
return stack[sp-1].int_value;
}


void init_glob_var(){
}

void pcode_main(){
LOADI(0) // int i
LOADI(0)
LOADBP
SHIFT(1)
STORE // i = 0

StartLoop_0:
LOADBP
SHIFT(1)
LOAD
LOADI(5)
LTI
IFN(EndLoop_0) // while (i < 5)

SAVEBP
LOADBP
LOAD
SHIFT(1)
LOAD
LOADI(1)
ADDI
LOADBP
LOAD
SHIFT(1)
STORE // i = i + 1
// the number of removed variables of this block is: 0
RESTOREBP

GOTO(StartLoop_0)
EndLoop_0:
// the number of removed variables of this block is: 1
}