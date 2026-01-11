%{


#include "Table_des_symboles.h"
#include "var.h"
#include "stack.h"
  
#include <stdio.h>
#include <stdlib.h>
  
extern int yylex();
extern int yyparse();


void yyerror (char* s) {
  printf ("%s\n",s);
  exit(0);
  }
		
int depth=0; // block depth
// pour recuperer le type soit du variable ou fonction
int current_type;
// pour stocker le numero de label du if, else, while
 int numFun=0;
int fun_depth = 0;
struct aStack *StructureControle;

%}

%union { 
  struct ATTRIBUTE * symbol_value;
  char * string_value;
  int int_value;
  float float_value;
  int type_value;
  int label_value;
  int offset_value;
}

%token <int_value> NUM
%token <float_value> DEC


%token INT FLOAT VOID

%token <string_value> ID
%token AO AF PO PF PV VIR
%token RETURN  EQ
%token <label_value> IF ELSE WHILE

%token <label_value> AND OR NOT DIFF EQUAL SUP INF
%token PLUS MOINS STAR DIV
%token DOT ARR

%nonassoc IFX
%left OR                       // higher priority on ||
%left AND                      // higher priority on &&
%left DIFF EQUAL SUP INF       // higher priority on comparison
%left PLUS MOINS               // higher priority on + - 
%left STAR DIV                 // higher priority on * /
%left DOT ARR                  // higher priority on . and -> 
%nonassoc UNA                  // highest priority on unary operator
%nonassoc ELSE


%{
char * type2string (int c) {
  switch (c)
    {
    case INT:
      return("int");
    case FLOAT:
      return("float");
    case VOID:
      return("void");
    default:
      return("type error");
    }  
};

 // dirty trick to end function init_glob_var() definition (see rule po : PO)
void end_glob_var_decl(){
  static int unfinished=1;
  if (unfinished) {
    unfinished = 0;
    printf("}\n\n");
  }
}

// Votre code C peut aller ci-dessous pour factoriser (un peu) le code des actions semantiques
 
  %}


%start prog  

// liste de tous les type des attributs des non terminaux que vous voulez manipuler l'attribut (il faudra en ajouter plein ;-) )
%type <type_value> type exp  typename
%type <int_value>  params
%type <int_value> arglist args inst
%type <string_value> fid fun_head
%type <type_value> app
%type <type_value> decl_list 
%%

 // O. Déclaration globale

prog : glob_decl_list              {}
;

glob_decl_list : glob_var_list glob_fun_list {}
;

glob_var_list : glob_var_list decl PV {}
| {printf("void init_glob_var(){\n"); // starting  function init_glob_var() definition in target code
 }
;

glob_fun_list : glob_fun_list fun {}
| fun {}
;

// I. Functions

fun : type fun_head fun_body {
  
  resetArgOffset();
  set_symbol_value($2, makeSymbol($1, 0, 0));
  if($1!=VOID)
    printf("EndFun_%d:\n",numFun);
  printf("}\n");
  numFun++;
 }
;

po: PO {end_glob_var_decl();}  // dirty trick to end function init_glob_var() definition in target code
  
fun_head : ID po PF            {
  // Pas de déclaration de fonction à l'intérieur de fonctions !
  if (depth>0) yyerror("Function must be declared at top level~!\n");
	printf("void pcode_%s(){\n",$1);

	resetLocalOffset();
	
	$$ = $1;
  }

| ID po params PF              {
   // Pas de déclaration de fonction à l'intérieur de fonctions !
  if (depth>0) yyerror("Function must be declared at top level~!\n");
  
  printf("void pcode_%s(){\n",$1);
  
  resetLocalOffset();
  $$ = $1;
 }
;

params: type ID vir params     {
  declareArg($2,$1);
} // récursion droite pour numéroter les paramètres du dernier au premier
| type ID                      {
  declareArg($2,$1);
}


vir : VIR                      {}
;

fun_body : fao block faf       {}
;

fao : AO                       {
  depth++;
  fun_depth = depth;
 }
;
faf : AF                       {
	depth--;
 };


// II. Block
block:
decl_list inst_list            {
  #ifdef DEBUG
  printf("// the number of removed variables of this block is: %d\n",$1);
#endif

  // à la fin de chaque bloque on supprime les variables glovale
  remove_local_variables($1);
  
};

// III. Declarations

decl_list : decl_list decl PV   {$$=$1+1;} 
|                               {$$=0;}
;

decl: var_decl                  {}
;

var_decl : type vlist          {}
;

vlist: vlist vir ID            {declareVar($3);}
| ID                           {declareVar($1);}
;

type
: typename                     {$$=$1; current_type=$$;}
;

typename // Utilisation des terminaux comme codage (entier) du type !!!
: INT                          {$$=INT;} 
| FLOAT                        {$$=FLOAT;}
| VOID                         {$$=VOID;}
;

// IV. Intructions

inst_list: inst_list inst   {} 
| inst                      {}
;

pv : PV                       {}
;
 
inst:
ao block af                   {}
| exp pv                      {}
| aff pv                      {}
| ret pv                      {}
| cond                        {}
| loop                        {}
| pv                          {}
;

// Accolades explicites pour gerer l'entrée et la sortie d'un sous-bloc

ao : AO                       {
								printf("SAVEBP\n"); 
                                depth++;
								resetLocalOffset();
}
;

af : AF                       {
  printf("RESTOREBP\n");
  depth--;
}
;


// IV.1 Affectations
aff : ID EQ exp               {			
		attribute a = get_symbol_value($1);
		if(a==NULL)
			yyerror("variable non declarer\n");
		//on traite maintenant seulement le cas INT -> FLOAT float x=5; inverse? int x = 1.0;??
		if(a->type == FLOAT && $3 == INT)
			printf("I2F2\n");
        if(a->type == INT && $3 == FLOAT)
          yyerror("error: convert float to int\n");
		
		if (a->depth == 0) {
            // cas global : addr absolue
            printf("LOADI(%d)\n", a->offset);
        } else {
            // Cas Local : addr relative au BP
            printf("LOADBP\n"); 
            int dist = depth - a->depth;
            while(dist > 0) {
                printf("LOAD\n"); // on remonte au BP du parent
                dist--;
            }
            printf("SHIFT(%d)\n", a->offset); // on ajoute l'offset
        }

		printf("STORE\n");
}
;


// IV.2 Return
ret : RETURN exp              {

    printf("LOADBP\n");
    
    for (int current_depth = depth; current_depth > fun_depth; current_depth--) {
        printf("LOAD\n");
    }
    printf("SHIFT(%d)\n", getNumArgs());
    printf("STORE\n");
#ifdef DEBUG
    printf("//Before cleaning: depth:%d fun:%d\n",depth,fun_depth);
#endif
    for (int d = depth; d > fun_depth; --d) {
      printf("RESTOREBP\n");
    }
    printf("GOTO(EndFun_%d)\n",numFun);
}
| RETURN PO PF                {
  for (int d = depth; d > fun_depth; --d) {
        printf("RESTOREBP\n");
    }
  printf("GOTO(EndFun_%d)\n", numFun);
}
;

// IV.3. Conditionelles
//           N.B. ces rêgles génèrent un conflit déclage reduction
//           qui est résolu comme on le souhaite par un décalage (shift)
//           avec ELSE en entrée (voir y.output)

cond :
if bool_cond inst {
  if(isBP(StructureControle)){
    printf("GOTO(End_%d)\n",get_value(StructureControle));
    printf("False_%d:\n",get_value(StructureControle));
  }
             } elsop       {
  ptr_decrease(StructureControle);
  if(isBP(StructureControle))
    printf("End_%d:\n",get_value(StructureControle));
               }
;

elsop : else inst              {
  if(!isBP(StructureControle)){
    int num_actuel = get_value(StructureControle);
   printf("End_%d:\n", num_actuel);
  }
             }
|                  %prec IFX   {
  int num_actuel = get_value(StructureControle);
                                printf("False_%d:\n", num_actuel);
} // juste un "truc" pour éviter le message de conflit shift / reduce
;

bool_cond : PO exp PF         {
  int num_actuel = get_value(StructureControle);
  if(!isBP(StructureControle))
    printf("IFN(False_%d)\n", num_actuel);
}
;

if : IF                       {
  add_value(StructureControle);
}
;

else : ELSE                   {
  if(!isBP(StructureControle)){
    int num_actuel = get_value(StructureControle);
    printf("GOTO(End_%d)\n", num_actuel);
    printf("False_%d:\n", num_actuel);
  }
}
;

// IV.4. Iterations

loop : while while_cond inst  {
  if(isBP(StructureControle)){
    printf("GOTO(StartLoop_%d)\n",get_value(StructureControle));
    printf("False_%d:\n",get_value(StructureControle));
  }else{
  printf("GOTO(StartLoop_%d)\n",get_value(StructureControle));
  printf("EndLoop_%d:\n",get_value(StructureControle));}
                        };

while_cond : PO exp PF        {
  if(!isBP(StructureControle)){
   printf("IFN(EndLoop_%d)\n",get_value(StructureControle));}
}

while : WHILE                 {
  add_value(StructureControle);
  printf("StartLoop_%d:\n",get_value(StructureControle));}
;


// V. Expressions

exp
// V.1 Exp. arithmetiques
: MOINS exp %prec UNA				 {
			if($2==INT){
			printf("MINUSI\n");
      $$ = INT;
			}	
			
			else if($2 == FLOAT){
			printf("MINUSF\n");
      $$ = FLOAT;
			}	
}
         // -x + y lue comme (- x) + y  et pas - (x + y)
| exp PLUS exp                {
			if($1==INT && $3==INT){
	      printf("ADDI\n");
		    $$ = INT;
			}
			else if($1==FLOAT && $3==FLOAT){
				printf("ADDF\n");
				$$ = FLOAT;
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("ADDF\n");
				$$ = FLOAT;
			}
			else{
			printf("I2F1\n");
			printf("ADDF\n");
			$$ = FLOAT;
			}
}
| exp MOINS exp               {
			if($1==INT && $3==INT){
	      printf("SUBI\n");
		    $$ = INT;
			}
			else if($1==FLOAT && $3==FLOAT){
				printf("SUBF\n");
				$$ = FLOAT;
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("SUBF\n");
				$$ = FLOAT;
			}
			else{
			printf("I2F1\n");
			printf("SUBF\n");
			$$ = FLOAT;
			}
}

| exp STAR exp                {
			if($1==INT && $3==INT){
	      printf("MULTI\n");
		    $$ = INT;
			}
			else if($1==FLOAT && $3==FLOAT){
				printf("MULTF\n");
				$$ = FLOAT;
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("MULTF\n");
				$$ = FLOAT;
			}
			else{
			printf("I2F1\n");
			printf("MULTF\n");
			$$ = FLOAT;
			}
}
| exp DIV exp                 {
      if($1==INT && $3==INT){
	      printf("DIVI\n");
		    $$ = INT;
			}
			else if($1==FLOAT && $3==FLOAT){
				printf("DIVF\n");
				$$ = FLOAT;
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("DIVF\n");
				$$ = FLOAT;
			}
			else{
			printf("I2F1\n");
			printf("DIVF\n");
			$$ = FLOAT;
			}
}
| PO exp PF                   {
      $$ = $2;
}
| ID                          {
		attribute a = get_symbol_value($1);	
		$$ = a->type;
		
		if (a->depth == 0) {
            printf("LOADI(%d)\n", a->offset);
        } else {
            printf("LOADBP\n");
            int dist = depth - a->depth;
            while(dist > 0) {
                printf("LOAD\n");
                dist--;
            }
            printf("SHIFT(%d)\n", a->offset);
        }

		printf("LOAD\n");
}
| app                         {$$=$1;}
| NUM                         {
      printf("LOADI(%d)\n", $1);
      $$ = INT;
}
| DEC                         {
			printf("LOADF(%f)\n",$1);
			$$ = FLOAT;
}


// V.2. Booléens

// une version min (sans la conversion à faire plus tard)
| NOT exp %prec UNA           {
  BP(StructureControle);
  int num = get_value(StructureControle);
  printf("IFT(False_%d)\n",get_value(StructureControle));
  printf("GOTO(True_%d)\n", num);
}
| exp INF exp                 {
      if($1==INT && $3==INT){
	      printf("LTI\n");
			}
			else if($1==FLOAT && $3==FLOAT){
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("LTF\n");
			}
			else{
			printf("I2F1\n");
			printf("LTF\n");
			}
}
| exp SUP exp                 {
		if($1==INT && $3==INT){
	      printf("GTI\n");
			}
			else if($1==FLOAT && $3==FLOAT){
				printf("GTF\n");
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("GTF\n");
			}
			else{
			printf("I2F1\n");
			printf("GTF\n");
			}
}
| exp EQUAL exp               {
			if($1==INT && $3==INT){
	      printf("EQI\n");
			}
			else if($1==FLOAT && $3==FLOAT){
				printf("EQF\n");
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("EQF\n");
			}
			else{
			printf("I2F1\n");
			printf("EQF\n");
			}
}
| exp DIFF exp                {
			if($1==INT && $3==INT){
	      printf("NEQI\n");
			}
			else if($1==FLOAT && $3==FLOAT){
				printf("NEQF\n");
			}
			else if($1 == FLOAT){
				printf("I2F2\n");
				printf("NEQF\n");
			}
			else{
			printf("I2F1\n");
			printf("NEQF\n");
			}
}
| exp AND{
  printf("IFN(False_%d)\n",get_value(StructureControle));
} exp                 {
  printf("IFN(False_%d)\n",get_value(StructureControle));
  printf("True_%d:\n",get_value(StructureControle));
  }
| exp OR{
  BP(StructureControle);
  printf("IFT(True_%d)\n",get_value(StructureControle));
} exp                  {
  printf("IFN(False_%d)\n",get_value(StructureControle));
  printf("True_%d:\n",get_value(StructureControle));
  }

;

// V.3 Applications de fonctions

app : fid PO args PF          {
  
  attribute a = get_symbol_value($1);
  $$ = a->type;
  printf("SAVEBP;\n");
  printf("CALL(pcode_%s)\n",$1);
  printf("RESTOREBP\n");
  if($3>0)
    printf("DROP(%d)\n",$3);
}

fid : ID                      {
  attribute a = get_symbol_value($1);
 if(a==NULL)
    yyerror("variable is not declared\n");
#ifdef DEBUG
  printf("//appel fonction %s, type %s\n", $1, type2string(a->type));
#endif
  //return
  switch(a->type){
  case INT:
    printf("LOADI(0)\n");
    break;
  case FLOAT:
    printf("LOADF(0)\n");
    break;
  case VOID:
    break;
  default:
    yyerror("invalide function return type\n");
  }
  $$ = $1;
}

args :  arglist               {$$ = $1;}
|                             {$$ = 0;} // pas d'argument
;

arglist : arglist VIR exp     {$$ = 1 + $1;} // récursion gauche pour empiler les arguements de la fonction de gauche à droite
| exp                         {$$ = 1;}
;



%% 
int main () {

  /* Ici on peut ouvrir le fichier source, avec les messages 
     d'erreur usuel si besoin, et rediriger l'entrée standard 
     sur ce fichier pour lancer dessus la compilation.
   */

char * header=
"// PCode Header\n\
#include \"PCode.h\"\n\
\n\
void pcode_main();\n\
void init_glob_var();\n\
\n\
int main() {\n\
init_glob_var();\n\
pcode_main();\n\
return stack[sp-1].int_value;\n\
}\n\
\n";  

printf("%s\n",header); // ouput header
StructureControle = makeStack();  
return yyparse (); // output your compilation
 
 
} 

