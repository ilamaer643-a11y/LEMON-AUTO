extends Control
var cash:int=150000
var market:Array=[]
var garage:Array=[]
var selected:Dictionary={}
var owned=false
var root:VBoxContainer
var info:VBoxContainer
var message=""
var player_name=""
var city=""
var query=""
var catalog:Array=[]
var plates:Array=[]
var ferrari_bought=false
var plate_offer={}
var cities_list=["Омск","Москва","Новосибирск","Тюмень","Екатеринбург"]
var road_estimates=[[0,2700,650,630,950],[2700,0,3350,2100,1800],[650,3350,0,1280,1600],[630,2100,1280,0,330],[950,1800,1600,330,0]]
var day:int=1
var jobs_done:int=0
var tutorial:int=0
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
	var cf=FileAccess.open("res://data/car_catalog.json",FileAccess.READ)
	if cf:
		var parsed=JSON.parse_string(cf.get_as_text())
		if parsed is Array: catalog=parsed
	load_game()
	if city.is_empty(): welcome()
	else:
		if market.is_empty(): generate()
		page(false)
func generate():
	market.clear()
	for i in range(24):
		var model_name:String=["ВАЗ 2114","LADA Kalina","LADA Priora","Renault Logan"][i%4]
		if i>=4 and not catalog.is_empty():
			var entry:Dictionary=catalog.pick_random()
			model_name=str(entry.brand)+" "+str(entry.model)
		market.append({"name":model_name,"city":city if i<4 else cities_list.pick_random(),"price":randi_range(85000,175000),"condition":randi_range(35,85),"mileage":randi_range(120000,280000),"inspected":false,"cost":0,"color":randf()})
func save_game():
	var f=FileAccess.open("user://lemon.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"cash":cash,"market":market,"garage":garage,"player_name":player_name,"city":city,"day":day,"jobs_done":jobs_done,"tutorial":tutorial,"plates":plates,"ferrari_bought":ferrari_bought}))
func load_game():
	if FileAccess.file_exists("user://lemon.json"):
		var f=FileAccess.open("user://lemon.json",FileAccess.READ)
		var d=JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			cash=int(d.get("cash",150000))
			market=d.get("market",[])
			garage=d.get("garage",[])
			player_name=d.get("player_name","")
			city=d.get("city","")
			day=int(d.get("day",1))
			jobs_done=int(d.get("jobs_done",0))
			tutorial=int(d.get("tutorial",0))
			plates=d.get("plates",[])
			ferrari_bought=d.get("ferrari_bought",false)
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
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",20)
	p.add_child(b)
	b.pressed.connect(func(): play_effect(); a.call())
func new_screen():
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	root=VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,16)
	root.add_theme_constant_override("separation",8)
	animate_page()
func welcome():
	new_screen()
	var hero=label(root,"ОПЕРАЦИЯ\nФЕРРАРИ",40)
	hero.modulate=Color("ff626b")
	hero.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var tagline=label(root,"От 150 тысяч до суперкара",22)
	tagline.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var space=Control.new()
	space.custom_minimum_size.y=30
	root.add_child(space)
	var intro=label(root,"Ты несколько лет работал и накопил 150 000 рублей. Теперь пора открыть собственный автомобильный бизнес. Твоя цель — Ferrari 296 GTB за 45 миллионов.",22)
	intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var name_input=LineEdit.new()
	name_input.virtual_keyboard_enabled=true
	name_input.add_theme_font_size_override("font_size",24)
	name_input.placeholder_text="Твоё имя"
	name_input.custom_minimum_size.y=56
	root.add_child(name_input)
	if OS.has_feature("web"):
		btn(root,"Ввести имя",func():
			var value=JavaScriptBridge.eval("window.prompt('Как тебя зовут?', '')",true)
			if value is String: name_input.text=value)
	var cities=OptionButton.new()
	cities.custom_minimum_size.y=56
	cities.add_theme_font_size_override("font_size",22)
	for c in ["Омск","Москва","Санкт-Петербург","Новосибирск","Тюмень","Екатеринбург","Казань","Краснодар","Владивосток","Красноярск","Уфа","Самара"]:
		cities.add_item(c)
	root.add_child(cities)
	btn(root,"Начать карьеру",func():
		player_name=name_input.text.strip_edges()
		if player_name.is_empty(): player_name="Новичок"
		city=cities.get_item_text(cities.selected)
		if market.is_empty(): generate()
		save_game()
		message="Миша: сначала диагностика, потом торг. Открой объявление."
		mentor_speak(message)
		page(false))
func page(o:bool):
	owned=o
	new_screen()
	label(root,"ОПЕРАЦИЯ ФЕРРАРИ",26)
	label(root,"%d руб."%cash,36)
	label(root,city+"  |  День %d"%day,18)
	label(root,"Цель: 45 000 000 руб.",18)
	if tutorial<5:
		var hint=label(root,["Миша: открой объявление и проверь машину.","Миша: попробуй договориться о цене.","Миша: купи машину, оставив резерв.","Миша: оцени расходы на ремонт.","Миша: продай машину и посчитай прибыль."][tutorial],18)
		hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var progress=ProgressBar.new()
	progress.max_value=45000000
	progress.value=cash
	progress.show_percentage=false
	root.add_child(progress)
	if not message.is_empty():
		var msg=label(root,message,18)
		msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var search=LineEdit.new()
	search.custom_minimum_size.y=48
	search.virtual_keyboard_enabled=true
	search.placeholder_text="Поиск по марке и модели"
	search.text=query
	root.add_child(search)
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone=12
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",12)
	scroll.add_child(list)
	var items=garage if owned else market
	for item in items:
		if not query.is_empty() and not str(item.name).to_lower().contains(query.to_lower()): continue
		var panel=PanelContainer.new()
		list.add_child(panel)
		var style=StyleBoxFlat.new()
		style.bg_color=Color("202b39")
		style.set_corner_radius_all(14)
		style.content_margin_left=16
		style.content_margin_right=16
		style.content_margin_top=12
		style.content_margin_bottom=12
		panel.add_theme_stylebox_override("panel",style)
		var card=VBoxContainer.new()
		panel.add_child(card)
		label(card,item.name,25)
		var price_label=label(card,"%d руб."%item.price,30)
		price_label.modulate=Color("a0e5b3")
		label(card,"%d км  |  %s"%[item.mileage,item.get("city",city)],18)
		btn(card,"Подробнее",func(): detail_page(item))
	search.text_submitted.connect(func(t): query=t; page(owned))
	if OS.has_feature("web"):
		btn(root,"Поиск",func():
			var value=JavaScriptBridge.eval("window.prompt('Марка или модель', '')",true)
			if value is String: query=value; page(owned))
	else: btn(root,"Найти",func(): query=search.text; page(owned))
	var nav=HBoxContainer.new()
	root.add_child(nav)
	btn(nav,"Рынок",func(): query=""; page(false))
	btn(nav,"Гараж",func(): query=""; page(true))
	btn(nav,"Миша",func(): mentor_speak("Сначала осмотр, потом торг."))
	var services=HBoxContainer.new()
	root.add_child(services)
	btn(services,"Работа",jobs_page)
	btn(services,"ГРЗ",plates_page)
	btn(services,"Ferrari",ferrari_page)
	if not owned: btn(root,"Следующий день",func(): day+=1; generate(); save_game(); page(false))
func detail_page(item:Dictionary):
	new_screen()
	btn(root,"Назад",func(): page(owned))
	label(root,"%d руб."%cash,28)
	info=VBoxContainer.new()
	root.add_child(info)
	select_car(item)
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
		btn(a,"МРЭО: присвоить номер",func(): assign_plate_page())
		btn(a,"Продать %d руб."%sale_price(),sell)
	else:
		btn(a,"Диагностика 500 руб.",inspect_car)
		btn(a,"Торг",haggle)
		label(a,"Доставка: %d руб. (оценка)"%delivery_cost(selected),18)
		btn(a,"Купить с доставкой",buy)
func refresh(s:String):
	message=s
	var item=selected
	save_game()
	detail_page(item)
func inspect_car():
	if selected.inspected or cash<500: return
	cash-=500
	selected.inspected=true
	if tutorial==0: tutorial=1
	selected.cost+=500
	refresh("Диагностика завершена")
func haggle():
	if selected.get("negotiated",false): return
	selected.negotiated=true
	if tutorial==1: tutorial=2
	if randf()<0.7:
		selected.price=int(selected.price*0.92)
		refresh("Продавец согласился")
	else: refresh("Продавец отказался")
func buy():
	var shipping=delivery_cost(selected)
	if cash<selected.price+shipping:
		refresh("Недостаточно денег")
		return
	cash-=int(selected.price)+shipping
	selected.cost+=shipping
	if shipping>0: day+=maxi(1,ceili(float(shipping)/5000.0))
	selected.city=city
	selected.cost+=selected.price
	garage.append(selected)
	if tutorial<3: tutorial=3
	market.erase(selected)
	message="Автомобиль куплен"
	play_effect(440.0)
	save_game()
	page(true)
func repair():
	if cash<8000 or selected.condition>=100: return
	cash-=8000
	selected.cost+=8000
	if tutorial==3: tutorial=4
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
	if tutorial>=3 and tutorial<5: tutorial=5
	if cash>=45000000: message+=" | Цель достигнута: Ferrari доступна!"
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

func jobs_page():
	new_screen()
	label(root,"Подработки",32)
	label(root,"Баланс: %d руб."%cash,26)
	var hint=label(root,"Даже без денег можно заработать на следующую сделку. Заказ занимает один игровой день.",20)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	btn(root,"Подбор автомобиля · 5 000 руб.",func(): complete_job(5000))
	btn(root,"Перегон автомобиля · 3 500 руб.",func(): complete_job(3500))
	btn(root,"Предпродажная подготовка · 2 000 руб.",func(): complete_job(2000))
	btn(root,"Назад",func(): page(false))
func complete_job(reward:int):
	reward=int(reward*randf_range(0.7,1.3))
	cash+=reward
	day+=1
	jobs_done+=1
	message="Заказ выполнен. Заработано %d руб."%reward
	save_game()
	play_effect(990.0)
	page(false)

func delivery_cost(item:Dictionary)->int:
	var origin=str(item.get("city",city))
	if origin==city: return 0
	var a=cities_list.find(origin)
	var b=cities_list.find(city)
	if a<0 or b<0: return 15000
	return int(road_estimates[a][b]*12+1500)
func plates_page():
	new_screen()
	label(root,"Госномера и МРЭО",28)
	label(root,"Баланс: %d руб."%cash,24)
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone=12
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if plate_offer.is_empty():
		var region=str({"Омск":55,"Москва":77,"Новосибирск":54,"Тюмень":72,"Екатеринбург":66}.get(city,55))
		var letter=["А","В","Е","К","М","Н","О","Р","С","Т","У","Х"].pick_random()
		plate_offer={"number":"%s %03d %s%s %s"%[letter,[111,222,333,555,777,999].pick_random(),letter,letter,region],"price":randi_range(30000,180000)}
	label(list,"Предложение рынка",22)
	btn(list,"%s | %d руб."%[plate_offer.number,plate_offer.price],purchase_plate)
	for plate in plates:
		label(list,str(plate.number)+" • на сохранении",22)
		btn(list,"Продать за %d руб."%int(plate.price*0.85),func(): sell_plate(plate))
	btn(root,"Назад",func(): page(false))
func purchase_plate():
	if cash<plate_offer.price: return
	for plate in plates:
		if plate.number==plate_offer.number: return
	for item in garage:
		if item.get("plate","")==plate_offer.number: return
	cash-=int(plate_offer.price)
	plates.append(plate_offer.duplicate())
	plate_offer={}
	save_game()
	plates_page()
func sell_plate(plate:Dictionary):
	if not plates.has(plate): return
	cash+=int(plate.price*0.85)
	plates.erase(plate)
	save_game()
	plates_page()
func assign_plate_page():
	new_screen()
	label(root,"МРЭО • госпошлина 3000 руб.",22)
	if selected.has("plate"): label(root,"Установлен: "+str(selected.plate),22)
	for plate in plates:
		btn(root,str(plate.number),func(): assign_plate(plate))
	btn(root,"Назад",func(): detail_page(selected))
func assign_plate(plate:Dictionary):
	if cash<3000 or not plates.has(plate): return
	if selected.has("plate"):
		plates.append({"number":selected.plate,"price":selected.get("plate_value",0)})
	cash-=3000
	selected.cost+=3000
	selected.plate=plate.number
	selected.plate_value=plate.price
	plates.erase(plate)
	save_game()
	detail_page(selected)
func ferrari_page():
	new_screen()
	label(root,"Ferrari 296 GTB",32)
	label(root,"45 000 000 руб.",32)
	label(root,"Тачка невозврата" if ferrari_bought else "Главная цель кампании",22)
	if not ferrari_bought:
		btn(root,"Купить Ferrari",purchase_ferrari)
	btn(root,"Назад",func(): page(false))
func purchase_ferrari():
	if ferrari_bought or cash<45000000: return
	cash-=45000000
	ferrari_bought=true
	garage.append({"name":"Ferrari 296 GTB","price":45000000,"condition":100,"mileage":0,"inspected":true,"cost":45000000,"city":city})
	message="Тачка невозврата! Кампания завершена. Свободная игра."
	save_game()
	mentor_speak(message)
	page(true)
