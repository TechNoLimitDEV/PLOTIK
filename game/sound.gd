extends Node
var sea=AudioStreamPlayer.new()
var wind=AudioStreamPlayer.new()
var music=AudioStreamPlayer.new()
var click=AudioStreamPlayer.new()
var foot=AudioStreamPlayer3D.new()
var delay=0.0
func wave(kind,length,loop=false):
 var a=AudioStreamWAV.new()
 a.mix_rate=22050
 a.format=AudioStreamWAV.FORMAT_16_BITS
 var size=int(length*22050)
 var data=PackedByteArray()
 data.resize(size*2)
 var rng=RandomNumberGenerator.new()
 rng.seed=54
 var smooth=0.0
 var notes=[220,329.63,392,493.88,440,293.66,246.94,329.63]
 for i in size:
  var t=i/22050.0
  var v=rng.randf_range(-1,1)
  smooth=lerpf(smooth,v,0.038)
  var value=0.0
  match kind:
   0: value=(smooth+0.022*v)*(0.55+0.43*sin(TAU*t/length))
   1: value=smooth*0.52+v*0.12
   2:
    var tone=TAU*notes[int(t/2)%8]*t
    value=(sin(tone)+0.4*sin(tone*1.5)+0.3*sin(tone*2))*0.16*sin(fmod(t,2)*PI/2)
   3: value=sin(2450*t)*exp(-t*32)*0.4
   4: value=(smooth*2+sin(680*t)*0.24)*exp(-t*27)
   5: value=(v*0.2+smooth)*exp(-t*20)
  data.encode_s16(i*2,int(clampf(value,-1,1)*32000))
 a.data=data
 if loop:
  a.loop_mode=AudioStreamWAV.LOOP_FORWARD
  a.loop_end=size
 return a
var wood
var sand
func _ready():
 for n in [sea,wind,music,click,foot]: add_child(n)
 sea.stream=wave(0,5,true)
 wind.stream=wave(1,2,true)
 music.stream=wave(2,16,true)
 click.stream=wave(3,0.22)
 wood=wave(4,0.23)
 sand=wave(5,0.23)
 for n in [sea,wind,music]: n.play()
func mix(v,weather,under):
 AudioServer.set_bus_volume_db(0,linear_to_db(v.master))
 music.volume_db=linear_to_db(v.music*0.38)
 wind.volume_db=linear_to_db(v.wind*(0.6 if weather in [1,2] else 0.06))
 sea.volume_db=linear_to_db(v.sea)
 sea.pitch_scale=0.52 if under else 1.0
 click.volume_db=linear_to_db(v.ui)
 foot.volume_db=linear_to_db(v.effects)
func step(dt,p,deck):
 delay-=dt
 if delay<=0 and p.moving and not p.swim:
  delay=0.37
  foot.position=Vector3(p.x,p.y,p.z)
  foot.stream=wood if deck else sand
  foot.play()
