JULIA ?= julia
OUT ?= outputs

.PHONY: run

run:
	$(JULIA) --project=../../.. run.jl "$(OUT)"
	test -s "$(OUT)/precharge.csv"
	test -s "$(OUT)/grid_connected.csv"
	test -s "$(OUT)/pack_current.svg"
