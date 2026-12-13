extends Control
var cash:int=150000
var market:Array=[]
var garage:Array=[]
var selected:Dictionary={}
var owned=false
var root:VBoxContainer
var info:VBoxContainer
var message=""
func _ready():
	var th=Theme.new()
	var normal=StyleBoxFlat.new()
	normal.bg_color=Color("222b39")
	normal.set_corner_radius_all(12)
	th.set_stylebox("normal","Button",normal)
	var active=normal.duplicate()
	active.bg_color=Color("9d283c")
	th.set_stylebox("pressed","Button",active)
	th.set_stylebox("hover","Button",active)
	theme=th
	RenderingServer.set_default_clear_color(Color("101722"))
	load_game()
	if market.is_empty(): generate()
	page(false)
func generate():
	market.clear()
	for i in range(8):
		market.append({"name":["ВАЗ 2114","LADA Kalina","LADA Priora","Renault Logan"][i%4],"price":randi_range(85000,175000),"condition":randi_range(35,85),"mileage":randi_range(120000,280000),"inspected":false,"cost":0,"color":randf()})
func save_game():
	var f=FileAccess.open("user://lemon.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"cash":cash,"market":market,"garage":garage}))
func load_game():
	if FileAccess.file_exists("user://lemon.json"):
		var f=FileAccess.open("user://lemon.json",FileAccess.READ)
		var d=JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			cash=int(d.get("cash",150000))
			market=d.get("market",[])
			garage=d.get("garage",[])
func label(p:Node,s:String,n:int=22):
	var l=Label.new()
	l.text=s
	l.add_theme_font_size_override("font_size",n)
	p.add_child(l)
	return l
func btn(p:Node,s:String,a:Callable):
	var b=Button.new()
	b.text=s
	b.custom_minimum_size=Vector2(0,56)
	b.add_theme_font_size_override("font_size",20)
	p.add_child(b)
	b.pressed.connect(func(): play_effect(); a.call())
func page(o:bool):
	owned=o
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	root=VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,16)
	label(root,"ОПЕРАЦИЯ ФЕРРАРИ",26)
	label(root,"%d руб."%cash,32)
	btn(root,"Совет Миши",func(): mentor_speak("Сначала осмотр, потом торг. Не трать все деньги на первую машину."))
	animate_page()
	var nav=HBoxContainer.new()
	root.add_child(nav)
	btn(nav,"Авторынок",func(): page(false))
	btn(nav,"Гараж (%d)"%garage.size(),func(): page(true))
	btn(nav,"Обновить рынок",func(): generate(); save_game(); page(false))
	label(root,message,18)
	var body=VBoxContainer.new()
	root.add_child(body)
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size.y=180
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	info=VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(info)
	var items=garage if owned else market
	for item in items:
		btn(list,"%s\n%d руб. • %d км"%[item.name,item.price,item.mileage],func(): select_car(item))
	if items.is_empty(): label(info,"Нет автомобилей")
	else: select_car(items[0])
func select_car(item:Dictionary):
	selected=item
	for child in info.get_children():
		info.remove_child(child)
		child.queue_free()
	var panel=PanelContainer.new()
	info.add_child(panel)
	var details=VBoxContainer.new()
	panel.add_child(details)
	label(details,item.name,30)
	label(details,"Карточка автомобиля",18)
	label(details,"Цена: %d руб. | Пробег: %d км"%[item.price,item.mileage])
	label(details,"Состояние: %d%%"%item.condition if item.inspected or owned else "Требуется диагностика")
	var a=VBoxContainer.new()
	info.add_child(a)
	if owned:
		btn(a,"Ремонт 8 000 руб.",repair)
		btn(a,"Продать %d руб."%sale_price(),sell)
	else:
		btn(a,"Диагностика 500 руб.",inspect_car)
		btn(a,"Торг",haggle)
		btn(a,"Купить",buy)
func refresh(s:String):
	message=s
	var item=selected
	save_game()
	page(owned)
	select_car(item)
func inspect_car():
	if selected.inspected or cash<500: return
	cash-=500
	selected.inspected=true
	selected.cost+=500
	refresh("Диагностика завершена")
func haggle():
	if selected.get("negotiated",false): return
	selected.negotiated=true
	if randf()<0.7:
		selected.price=int(selected.price*0.92)
		refresh("Продавец согласился")
	else: refresh("Продавец отказался")
func buy():
	if cash<selected.price:
		refresh("Недостаточно денег")
		return
	cash-=int(selected.price)
	selected.cost+=selected.price
	garage.append(selected)
	market.erase(selected)
	message="Автомобиль куплен"
	play_effect(440.0)
	save_game()
	page(true)
func repair():
	if cash<8000 or selected.condition>=100: return
	cash-=8000
	selected.cost+=8000
	selected.condition=mini(100,int(selected.condition)+20)
	refresh("Ремонт выполнен")
func sale_price()->int:
	return int(selected.price*(0.65+float(selected.condition)/100.0))
func sell():
	var p=sale_price()
	cash+=p
	play_effect(990.0)
	message="Продано. Прибыль: %d руб."%(p-selected.cost)
	garage.erase(selected)
	save_game()
	page(true)
var sound_player:AudioStreamPlayer
func play_effect(freq:float=660.0):
	if not is_instance_valid(sound_player):
		sound_player=AudioStreamPlayer.new()
		add_child(sound_player)
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var bytes=PackedByteArray()
	bytes.resize(6614)
	for i in range(3307):
		var t=float(i)/22050.0
		var sample=int(sin(TAU*freq*t)*12000.0*exp(-t*24.0))
		bytes.encode_s16(i*2,sample)
	wav.data=bytes
	sound_player.stream=wav
	sound_player.play()
func mentor_speak(words:String):
	var voices=DisplayServer.tts_get_voices_for_language("ru")
	if not voices.is_empty():
		DisplayServer.tts_speak(words,voices[0],80,0.85,0.9)
func animate_page():
	root.modulate.a=0.0
	create_tween().tween_property(root,"modulate:a",1.0,0.18)
