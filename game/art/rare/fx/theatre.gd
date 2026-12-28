extends "special.gd"


func perform(c: Control,box: Rect2,form: Dictionary,action: String,progress: float) -> void:
	setup(form,action,progress)
	if not bind(form): return
	mount(c,box)
	scenery()
	prism()
	match grade:
		"A": standard()
		"S": special(false)
		"EX": grand(false)
	actor()
	if grade=="EX": grand(true)
	if grade=="S": special(true)
	exchange()
	foreground()
	finish()
