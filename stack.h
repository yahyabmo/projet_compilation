#ifndef __STACK_H
#define __STACK_H

#define SIZE 100

struct aStack;

struct aStack* makeStack();

void ptr_decrease(struct aStack *a);

//via ptr
int get_value(struct aStack *a);

//ptr++, =value, value++
void add_value(struct aStack *a);

void BP(struct aStack *a);

int isBP(struct aStack *a);
#endif
