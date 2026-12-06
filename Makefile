SHELL := /bin/sh

.PHONY: lab1 lab2 check down

lab1:
	$(MAKE) -C lab_1 run

lab2:
	$(MAKE) -C lab_2 run

check:
	$(MAKE) -C lab_1 check
	$(MAKE) -C lab_2 check

down:
	$(MAKE) -C lab_1 down
	$(MAKE) -C lab_2 down
