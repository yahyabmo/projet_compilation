// Begin PCode Header
#include "PCode.h"

void pcode_main();
void init_glob_var();

int main() {
init_glob_var();
pcode_main();
return stack[sp-1].int_value;
}
// End PCode Header

void init_glob_var(){
}

void pcode_main() {
  //int x;
  LOADI(0);
  //if(x||1)
  // x
  LOADBP;
  SHIFT(1);
  LOAD;
  // paresseuse
  IFT(True_0);
  // false donc 1
  LOADI(1);
  // paresseuse 
  IFT(True_0);
 True_0:
  // x de if
  SAVEBP
  LOADBP;
  LOAD;
  SHIFT(1);
  LOAD;
  RESTOREBP;
  GOTO(End_0);
 False_0:
  SAVEBP;
  LOAD(1);
  RESTOREBP;
 End_0:
