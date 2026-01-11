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
  LOADI(0);
}

void pcode_random(){
  //if(a && 1)
  //on commence par a
  LOADBP;
  SHIFT(-2);
  LOAD;
  // paresseuse
  IFN(False_0);
  //b
  LOAD(1);
  IFT(True_0);
  // cas vrai
 True_0:
  SAVEBP;
  // *return a*
  //a
  LOADBP;
  LOAD;
  SHIFT(-2);
  LOAD;
  // return
  LOADBP;
  LOAD;
  SHIFT(-3);
  STORE;
  RESTOREBP;
  GOTO(EndFun_0);

 False_0:
  // la même chose
}

void pcode_main() {
  LOADI(0);

  // return random
  LOADI(0)
  // a pour params
  LOADBP;
  SHIFT(1);
  LOAD;
  // x pour params
  LOADI(0);
  LOAD;
  // call
  SAVEBP;
  CALL(pcode_random);
  RESTOREBP;
  DROP(2);
}
