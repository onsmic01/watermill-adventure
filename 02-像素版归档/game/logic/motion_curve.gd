extends RefCounted
# GDScript port of gre/bezier-easing (7f221d9), MIT, Gaëtan Renaudeau.
# Algebraic solver by Dmitry Baranovskiy. See res://bezier-easing-LICENSE.txt.
# Both Y handles are fixed (0, 1) so the motion eases to rest at each end.
static func ease_at(x:float, x1:float, x2:float)->float:
	if x <= 0.0 or x >= 1.0:
		return clampf(x, 0., 1.)
	var a := (3.*x1 - 3.*x2 + 1.)*.5
	var j := 1./maxf(x1, sqrt(x))
	var k := x*j
	var l := k*j
	var s := x1*j
	var q := (x2 - 2.*x1)*l
	var m := s*s + q
	var h := -s*(s*s + 1.5*q) - a*k*l
	var disc := h*h - m*m*m
	var v := 0.
	if m <= 0. or disc > 1e-12*h*h:
		var root := pow(absf(h) + sqrt(maxf(0.,disc)), 1./3.)
		if h >= 0.: root = -root
		if root != 0.: v = root + m/root
	else:
		var r := sqrt(m)
		v = 2.*r*cos(acos(clampf(-h/(m*r), -1., 1.))/3.)
	var t := minf(1., k/(v+s))
	return t*t*(3.-2.*t)
