#include "Table_des_symboles.h"
#include <stdio.h>
#include "y.tab.h"

extern void yyerror(char *s);
extern int depth;
extern int current_type;

static int global_offset = 0;  
static int local_offset = 1;

static int arg_offset = -1; // Offset pour les arguments de fonction

void declareVar(char *v){
  //fonction dans la pile et les variables?? mais locale!!
  
  int offset_to_use = (depth == 0) ? global_offset++ : local_offset++;

#ifdef DEBUG
  printf("//var/fun name: %s, type: %s, offset: %s",v, type2string(current_type), offset_to_use);
#endif
  
  set_symbol_value(v, makeSymbol(current_type, offset_to_use, depth));

  switch(current_type){
  case INT:
    printf("LOADI(0)\n");
    break;
  case FLOAT:
    printf("LOADF(0.0)\n");
    break;
  default:
    yyerror("invalide variable type");	
  }
}

// Déclare un argument avec un offset spécifique (ex: -1, -2)
// depth est fixée à 1 pour les arguments de fonction
void declareArg(char *v,int type) {
  set_symbol_value(v, makeSymbol(type, arg_offset, 1));
  #ifdef DEBUG
  printf("//declarArg: %s %s %d\n",type2string(type), v, arg_offset);
  #endif
  // On décrémente pour le prochain argument
  arg_offset--;
}


void resetArgOffset() {
  arg_offset = -1; 
}

void resetLocalOffset() {
  local_offset = 1; 
}

int getNumArgs(){
  return arg_offset;
}
