extends Control

var progress:=0.0
func _process(delta:float) -> void:
	progress=minf(1,progress+delta*.82)
	queue_redraw()

func _draw() -> void:
	var c:=size*.5
	var k:=minf(size.x/1120,size.y/660)
	draw_set_transform(c,0,Vector2.ONE*k)
	var brass:=Color("#cea978")
	for side:float in [-1.,1.]:
		var y:=side*64.
		draw_line(Vector2(-165*progress,y),Vector2(165*progress,y),brass,1.4,true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,y-5),Vector2(9,y),Vector2(0,y+5),Vector2(-9,y)]),brass)
		draw_arc(Vector2.ZERO,104,side*PI/2-.64*progress,side*PI/2+.64*progress,32,brass,2,true)
	for x:float in [-12.,12.]:
		draw_line(Vector2(x,-120),Vector2(x,-87),brass,3,true)
