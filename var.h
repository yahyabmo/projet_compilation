#ifndef VAR_H
#define VAR_H

void declareVar(char *s);
void declareArg(char *v, int current_type);
void resetArgOffset();
void resetLocalOffset();
int getNumArgs();

#endif
