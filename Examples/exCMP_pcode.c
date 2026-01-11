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
LOADI(0) // decl x
LOADI(0) // decl y
}

void pcode_main(){
LOADI(10)
LOADI(0)
STORE // x = 10

LOADI(0)
LOAD
LOADI(10)
EQI
IFN(False_0) // if(x==10)

SAVEBP
LOADI(0)
LOADI(0)
STORE // x = 0
// the number of removed variables of this block is: 0
RESTOREBP

False_0:
LOADI(0)
LOAD
LOADI(5)
GTI
IFN(False_1) // if(x>5)

SAVEBP
LOADI(1)
LOADI(1)
STORE // y = 1
// the number of removed variables of this block is: 0
RESTOREBP

False_1:
// the number of removed variables of this block is: 0
}