extends Control
var cash:int=150000
var market:Array=[]
var garage:Array=[]
var selected:Dictionary={}
var owned=false
var root:VBoxContainer
var screen_accent=Color("f45b69")
var info:VBoxContainer
var message=""
var player_name=""
var city=""
var query=""
var affordable_only=false
var favorites_only=false
var catalog:Array=[]
var photo_index:Dictionary={}
var plates:Array=[]
var ferrari_bought=false
var plate_offer={}
var cities_list=["Омск","Москва","Новосибирск","Тюмень","Екатеринбург"]
var road_estimates=[[0,2700,650,630,950],[2700,0,3350,2100,1800],[650,3350,0,1280,1600],[630,2100,1280,0,330],[950,1800,1600,330,0]]
var day:int=1
var hour:int=9
var minute:int=0
var clock_fraction:float=0.0
var time_speed:int=1
var clock_label:Label
var active_job:Dictionary={}
var job_day:int=0
var first_year_win:bool=false
var deals:Array=[]
var reputation:int=0
var jobs_done:int=0
var tutorial:int=0
func _ready():
	get_tree().node_added.connect(configure_scroll_child)
	theme=build_theme()
	RenderingServer.set_default_clear_color(Color("0c1017"))
	var cf=FileAccess.open("res://data/car_catalog.json",FileAccess.READ)
	if cf:
		var parsed=JSON.parse_string(cf.get_as_text())
		if parsed is Array: catalog=parsed
	var pf=FileAccess.open("res://data/photos/index.json",FileAccess.READ)
	if pf:
		var photo_data=JSON.parse_string(pf.get_as_text())
		if photo_data is Dictionary: photo_index=photo_data
	load_game()
	if city.is_empty(): welcome()
	else:
		if market.is_empty(): generate()
		page(false)
func generate():
	var retained:Array=[]
	for car in market:
		if car.get("favorite",false) or randf()<0.45: retained.append(car)
	market=retained
	if market.size()>=24: return
	for i in range(24-market.size()):
		var model_name:String=["ВАЗ 2114","LADA Kalina","LADA Priora","Renault Logan"][i%4]
		var base_price=120000
		if i>=4 and not catalog.is_empty():
			var entry:Dictionary=catalog.pick_random()
			model_name=str(entry.brand)+" "+str(entry.model)
			base_price=estimated_market_base(str(entry.brand))
		market.append({"name":model_name,"city":city if i<4 else cities_list.pick_random(),"price":int(base_price*randf_range(0.72,1.45)),"condition":randi_range(35,85),"mileage":randi_range(120000,280000),"inspected":false,"cost":0,"color":randf()})
func save_game():
	var f=FileAccess.open("user://lemon.tmp",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"cash":cash,"market":market,"garage":garage,"player_name":player_name,"city":city,"day":day,"hour":hour,"minute":minute,"active_job":active_job,"job_day":job_day,"first_year_win":first_year_win,"deals":deals,"reputation":reputation,"jobs_done":jobs_done,"tutorial":tutorial,"plates":plates,"ferrari_bought":ferrari_bought}))
	if f:
		f.close()
		var dir=DirAccess.open("user://")
		if dir.file_exists("lemon.json"): dir.copy("lemon.json","lemon.backup.json")
		dir.rename("lemon.tmp","lemon.json")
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
			hour=int(d.get("hour",9))
			minute=int(d.get("minute",0))
			active_job=d.get("active_job",{})
			job_day=int(d.get("job_day",0))
			first_year_win=d.get("first_year_win",false)
			deals=d.get("deals",[])
			reputation=int(d.get("reputation",0))
			jobs_done=int(d.get("jobs_done",0))
			tutorial=int(d.get("tutorial",0))
			plates=d.get("plates",[])
			ferrari_bought=d.get("ferrari_bought",false)
func label(p:Node,s:String,n:int=22):
	var l=Label.new()
	l.text=s
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",n)
	p.add_child(l)
	return l
func btn(p:Node,s:String,a:Callable):
	var b=Button.new()
	b.text=s
	b.mouse_filter=Control.MOUSE_FILTER_PASS
	b.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.custom_minimum_size=Vector2(0,56)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",20)
	p.add_child(b)
	b.pressed.connect(func(): play_effect(); a.call())
	return b
func surface(parent:Node, shade:String="171e29")->VBoxContainer:
	var panel=PanelContainer.new()
	panel.mouse_filter=Control.MOUSE_FILTER_PASS
	parent.add_child(panel)
	var style=StyleBoxFlat.new()
	style.bg_color=Color(shade).lerp(screen_accent,0.065)
	style.set_border_width_all(1)
	style.border_color=Color("343d4b").lerp(screen_accent,0.28)
	style.set_corner_radius_all(18)
	style.content_margin_left=16
	style.content_margin_right=16
	style.content_margin_top=14
	style.content_margin_bottom=14
	panel.add_theme_stylebox_override("panel",style)
	var content=VBoxContainer.new()
	content.mouse_filter=Control.MOUSE_FILTER_PASS
	content.add_theme_constant_override("separation",8)
	panel.add_child(content)
	return content
func muted(parent:Node, words:String, n:int=17):
	var l=label(parent,words,n)
	l.modulate=Color("a7afbf")
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l
func primary(parent:Node, words:String, action:Callable):
	btn(parent,words,action)
	var button=parent.get_child(parent.get_child_count()-1)
	var style=StyleBoxFlat.new()
	style.bg_color=screen_accent.darkened(0.30)
	style.set_corner_radius_all(12)
	style.set_border_width_all(1)
	style.border_color=screen_accent
	button.add_theme_stylebox_override("normal",style)
func money(amount:int)->String:
	var digits=str(absi(amount))
	var result=""
	for i in range(digits.length()):
		if i>0 and (digits.length()-i)%3==0: result+=" "
		result+=digits[i]
	return ("-" if amount<0 else "")+result+" руб."
func new_screen():
	queue_redraw()
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	root=VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left=18
	root.offset_right=-18
	root.offset_top=18
	root.offset_bottom=-18
	root.add_theme_constant_override("separation",10)
	animate_page()
func scrolling(parent:Node)->VBoxContainer:
	var scroll=ScrollContainer.new()
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus=false
	scroll.clip_contents=true
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone=5
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var content=VBoxContainer.new()
	content.mouse_filter=Control.MOUSE_FILTER_PASS
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",12)
	scroll.add_child(content)
	return content
func welcome():
	screen_accent=Color("f45b69")
	new_screen()
	var content=scrolling(root)
	muted(content,"КАРЬЕРА  /  НОВАЯ ИГРА")
	var hero=surface(content,"40232c")
	var headline=label(hero,"ОПЕРАЦИЯ\nФЕРРАРИ",40)
	headline.modulate=Color("ff6875")
	muted(hero,"От первой сделки до суперкара",20)
	var capital=surface(content)
	muted(capital,"СТАРТОВЫЙ КАПИТАЛ")
	label(capital,"150 000 руб.",38)
	muted(capital,"Ты накопил деньги и решил открыть автомобильный бизнес. Твоя цель — Ferrari 296 GTB за 45 миллионов.",21)
	var form=surface(content)
	label(form,"Твой профиль",25)
	var name_input=LineEdit.new()
	name_input.virtual_keyboard_enabled=true
	name_input.placeholder_text="Имя игрока"
	name_input.custom_minimum_size.y=56
	form.add_child(name_input)
	if OS.has_feature("web"):
		btn(form,"Ввести имя",func():
			var value=JavaScriptBridge.eval("window.prompt('Как тебя зовут?', '')",true)
			if value is String: name_input.text=value)
	muted(form,"Город начала карьеры")
	var cities=OptionButton.new()
	cities.custom_minimum_size.y=56
	for c in ["Омск","Москва","Санкт-Петербург","Новосибирск","Тюмень","Екатеринбург","Казань","Краснодар","Владивосток","Красноярск","Уфа","Самара"]:
		cities.add_item(c)
	form.add_child(cities)
	primary(root,"Начать карьеру",func():
		player_name=name_input.text.strip_edges()
		if player_name.is_empty(): player_name="Новичок"
		city=cities.get_item_text(cities.selected)
		if market.is_empty(): generate()
		save_game()
		message="Миша: сначала диагностика, потом торг."
		page(false))
func page(o:bool):
	screen_accent=Color("4fc8a1") if o else Color("f45b69")
	owned=o
	new_screen()
	var top=HBoxContainer.new()
	root.add_child(top)
	var heading=VBoxContainer.new()
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	clock_label=label(heading,calendar_text(),16)
	var balance_label=label(heading,money(cash),30)
	balance_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	var profile=Button.new()
	profile.text="Профиль"
	profile.custom_minimum_size=Vector2(100,48)
	top.add_child(profile)
	profile.pressed.connect(business_page)
	var content=scrolling(root)
	var dashboard=surface(content,"243142")
	var headline=HBoxContainer.new()
	dashboard.add_child(headline)
	var greeting=label(headline,"Мой гараж" if owned else "Авторынок",30)
	greeting.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var inbox=Button.new()
	inbox.text="Миша"
	inbox.custom_minimum_size=Vector2(90,48)
	headline.add_child(inbox)
	inbox.pressed.connect(mentor_page)
	muted(dashboard,"%d автомобилей в гараже  •  %d объявлений"%[garage.size(),market.size()],17)
	if not message.is_empty():
		muted(dashboard,message,17)
		message=""
	if not query.is_empty():
		btn(content,"Поиск: "+query+"  ×",func(): query=""; page(owned))
	var filters=HBoxContainer.new()
	content.add_child(filters)
	btn(filters,"Поиск",func(): search_page())
	if not owned: btn(filters,"Обновить рынок",func(): generate(); save_game(); page(false))
	var items=garage if owned else market
	if not owned:
		var chips=HBoxContainer.new()
		content.add_child(chips)
		btn(chips,"В бюджете ✓" if affordable_only else "В бюджете",func(): affordable_only=not affordable_only; page(false))
		btn(chips,"Избранное ✓" if favorites_only else "Избранное",func(): favorites_only=not favorites_only; page(false))
	var count=0
	for item in items:
		if not owned and affordable_only and int(item.price)+delivery_cost(item)>cash: continue
		if not owned and favorites_only and not item.get("favorite",false): continue
		if not query.is_empty() and not str(item.name).to_lower().contains(query.to_lower()): continue
		count+=1
		var card=surface(content,"233039" if owned else "242b38")
		vehicle_photo(card,item,false)
		muted(card,"В ГАРАЖЕ" if owned else "ЧАСТНОЕ ОБЪЯВЛЕНИЕ")
		var name_label=label(card,item.name,25)
		name_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var price_label=label(card,money(int(item.price)),32)
		price_label.modulate=Color("9ee3b6")
		muted(card,"%s  •  %s км"%[item.get("city",city),str(item.mileage)])
		muted(card,"Диагностика пройдена" if item.inspected else "Состояние не проверено")
		var actions=HBoxContainer.new()
		card.add_child(actions)
		primary(actions,"Подробнее" if not owned else "Управление",func(): detail_page(item))
		if not owned:
			var favorite=Button.new()
			favorite.text="♥" if item.get("favorite",false) else "♡"
			favorite.custom_minimum_size=Vector2(58,56)
			favorite.add_theme_font_size_override("font_size",28)
			actions.add_child(favorite)
			favorite.pressed.connect(func():
				item["favorite"]=not item.get("favorite",false)
				favorite.text="♥" if item.favorite else "♡"
				save_game())
	if count==0:
		var empty=surface(content,"263246")
		label(empty,"Нет подходящих автомобилей",25)
		muted(empty,"В гараже пока пусто." if owned else "Измени условия поиска или найди объявления по конкретной модели.")
		if not query.is_empty() and not owned:
			primary(empty,"Найти по всей базе",func(): search_catalog())
		btn(empty,"Сбросить фильтры",func(): query=""; affordable_only=false; favorites_only=false; page(owned))
	var nav_shell=surface(root,"111722")
	var nav=HBoxContainer.new()
	nav_shell.add_child(nav)
	if owned:
		btn(nav,"Рынок",func(): query=""; page(false))
		primary(nav,"Гараж",func(): query=""; page(true))
	else:
		primary(nav,"Рынок",func(): query=""; page(false))
		btn(nav,"Гараж",func(): query=""; page(true))
	btn(nav,"Бизнес",business_page)
	btn(nav,"Карьера",career_hub)
func business_page():
	screen_accent=Color("66a8ff")
	new_screen()
	var content=scrolling(root)
	muted(content,"ЛИЧНЫЙ КАБИНЕТ  /  ДЕНЬ %d"%day)
	label(content,player_name,34)
	muted(content,city)
	var wallet=surface(content,"21342f")
	muted(wallet,"СВОБОДНЫЕ СРЕДСТВА")
	var balance=label(wallet,money(cash),38)
	balance.modulate=Color("83e6b1")
	var assets=0
	for car in garage: assets+=int(car.price)
	for plate in plates: assets+=int(plate.price)
	stat_line(wallet,"Активы по цене покупки",money(assets))
	stat_line(wallet,"Всего капитал",money(cash+assets))
	var stats=HBoxContainer.new()
	content.add_child(stats)
	var cars=surface(stats)
	cars.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	muted(cars,"АВТОМОБИЛИ")
	label(cars,str(garage.size()),36)
	var orders=surface(stats)
	orders.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	muted(orders,"ЗАКАЗЫ")
	label(orders,str(jobs_done),36)
	label(content,"Направления бизнеса",26)
	business_tile(content,"01","Подработки","Заработок без покупки автомобиля",jobs_page)
	business_tile(content,"02","Госномера и МРЭО","Коллекция и регистрация",plates_page)
	business_tile(content,"03","Путь к Ferrari","Прогресс главной цели",ferrari_page)
	business_tile(content,"04","Наставник Миша","Советы по первой сделке",mentor_page)
	btn(root,"На авторынок",func(): page(false))
func business_tile(parent:Node,num:String,heading:String,description:String,action:Callable):
	var tile=surface(parent)
	muted(tile,num+"  /  БИЗНЕС",14)
	label(tile,heading,25)
	muted(tile,description,17)
	btn(tile,"Открыть",action)
func mentor_page():
	screen_accent=Color("66a8ff")
	new_screen()
	var content=scrolling(root)
	label(content,"Миша",34)
	muted(content,"Наставник • автомобильный бизнес")
	var bubble=surface(content,"263246")
	label(bubble,"Привет, "+player_name+"!",24)
	muted(bubble,"Не спеши тратить весь капитал. Оставляй деньги на диагностику, доставку и ремонт.",21)
	var advice=surface(content)
	label(advice,"Следующий шаг",23)
	var hints=["Найди машину и проверь состояние.","Попробуй снизить цену.","Купи автомобиль с запасом денег.","Оцени выгоду ремонта.","Продай автомобиль.","Сравнивай полную себестоимость и цену продажи."]
	muted(advice,hints[clampi(tutorial,0,5)],21)
	btn(advice,"Прослушать совет",func(): mentor_speak(hints[clampi(tutorial,0,5)]))
	primary(root,"Вернуться на рынок",func(): page(false))
func search_page():
	new_screen()
	label(root,"Поиск автомобилей",30)
	var field=LineEdit.new()
	field.text=query
	field.placeholder_text="Марка или модель"
	field.custom_minimum_size.y=56
	root.add_child(field)
	if OS.has_feature("web"):
		btn(root,"Ввести запрос",func():
			var value=JavaScriptBridge.eval("window.prompt('Марка или модель', '')",true)
			if value is String: field.text=value)
	primary(root,"Показать результаты",func():
		query=field.text.strip_edges()
		if not owned and not query.is_empty(): search_catalog()
		else: page(owned))
	btn(root,"Сбросить",func(): query=""; page(owned))
	btn(root,"Назад",func(): page(owned))
func detail_page(item:Dictionary):
	new_screen()
	btn(root,"Назад к списку",func(): page(owned))
	muted(root,"Баланс: "+money(cash))
	info=scrolling(root)
	select_car(item)
func select_car(item:Dictionary):
	selected=item
	for child in info.get_children():
		info.remove_child(child)
		child.queue_free()
	var details=surface(info)
	vehicle_photo(details,item,true)
	muted(details,"МОЙ АВТОМОБИЛЬ" if owned else "ОБЪЯВЛЕНИЕ • ЧАСТНОЕ ЛИЦО")
	label(details,item.name,30)
	var price_title=label(details,money(int(item.price)),38)
	price_title.modulate=Color("83e6b1")
	muted(details,"%s  •  %s км"%[item.get("city",city),str(int(item.mileage))])
	if not message.is_empty(): muted(details,message)
	var diagnostic=surface(info,"202e39")
	label(diagnostic,"Техническое состояние",25)
	if item.inspected or owned:
		ensure_parts(item)
		var condition=int(item.condition)
		var bar=ProgressBar.new()
		bar.max_value=100
		bar.value=condition
		bar.custom_minimum_size.y=22
		diagnostic.add_child(bar)
		muted(diagnostic,"Общая оценка: %d из 100"%condition)
		for part in item.parts:
			part_meter(diagnostic,part,int(item.parts[part]))
		muted(diagnostic,"Требуется ремонт" if condition<60 else ("Есть следы эксплуатации" if condition<85 else "Хорошее состояние"))
	else:
		muted(diagnostic,"Состояние неизвестно. Проверь автомобиль перед покупкой.")
		btn(diagnostic,"Провести диагностику • 500 руб.",inspect_car)
	var deal=surface(info,"20362f")
	label(deal,"Экономика сделки",25)
	if owned:
		stat_line(deal,"Вложено",money(int(item.cost)))
		stat_line(deal,"Оценка продажи",money(sale_price()))
		stat_line(deal,"Ожидаемый результат",money(sale_price()-int(item.cost)))
		btn(deal,"Сервис и ремонт",service_page)
		btn(deal,"Госномер и МРЭО",assign_plate_page)
		primary(deal,"Управлять объявлением" if item.has("listing") else "Выставить на продажу",listing_page)
	else:
		stat_line(deal,"Цена продавца",money(int(item.price)))
		stat_line(deal,"Доставка (оценка)",money(delivery_cost(item)))
		stat_line(deal,"Остаток после покупки",money(cash-int(item.price)-delivery_cost(item)))
		btn(deal,"Переговоры с продавцом",negotiation_page)
		primary(deal,"Купить • "+money(int(item.price)+delivery_cost(item)),buy)
func stat_line(parent:Node,key:String,value:String):
	var line=HBoxContainer.new()
	parent.add_child(line)
	var k=muted(line,key,17)
	k.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var v=label(line,value,19)
	v.autowrap_mode=TextServer.AUTOWRAP_OFF
	v.size_flags_horizontal=Control.SIZE_SHRINK_END
	v.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
func negotiation_page():
	screen_accent=Color("66a8ff")
	new_screen()
	btn(root,"Назад к автомобилю",func(): detail_page(selected))
	var chat=scrolling(root)
	label(chat,"Переписка с продавцом",28)
	muted(chat,selected.name)
	var seller=surface(chat)
	muted(seller,"ПРОДАВЕЦ")
	label(seller,"Здравствуйте! Автомобиль ещё в продаже.",21)
	var price=surface(chat)
	muted(price,"ЦЕНА")
	label(price,money(int(selected.price)),30)
	if selected.get("negotiated",false):
		muted(chat,"Переговоры по этому объявлению завершены.")
	else:
		var offer=surface(chat,"263246")
		muted(offer,"ВАШЕ ПРЕДЛОЖЕНИЕ")
		label(offer,"Готов забрать за "+money(int(selected.price*0.92)),22)
		primary(root,"Отправить предложение",haggle)
func refresh(s:String):
	message=s
	var item=selected
	save_game()
	detail_page(item)
func inspect_car():
	if selected.inspected: return
	if cash<500:
		refresh("Недостаточно денег для диагностики")
		return
	cash-=500
	advance_time(2)
	selected.inspected=true
	ensure_parts(selected)
	if tutorial==0: tutorial=1
	selected.cost+=500
	refresh("Диагностика завершена")
func haggle():
	if selected.get("negotiated",false): return
	if not market.has(selected): return
	selected.negotiated=true
	advance_time(1)
	if tutorial==1: tutorial=2
	if randf()<0.7:
		selected["reference_price"]=int(selected.get("reference_price",selected.price))
		selected.price=int(selected.price*0.92)
		refresh("Продавец согласился")
	else: refresh("Продавец отказался")
func buy():
	if not market.has(selected): return
	var shipping=delivery_cost(selected)
	if cash<selected.price+shipping:
		refresh("Недостаточно денег")
		return
	cash-=int(selected.price)+shipping
	advance_time(2)
	selected.cost+=shipping
	if shipping>0:
		for d in range(maxi(1,ceili(float(shipping)/5000.0))):
			day+=1
			advance_listings()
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
	return market_value(selected)
func sell():
	if not garage.has(selected) or not selected.has("listing"): return
	var p=int(selected.listing.get("offer",0))
	if p<=0: return
	cash+=p
	deals.push_front({"name":selected.name,"revenue":p,"cost":int(selected.cost),"day":day})
	reputation+=1
	advance_time(1)
	play_effect(990.0)
	message="Продано. Прибыль: %d руб."%(p-selected.cost)
	garage.erase(selected)
	if tutorial>=3 and tutorial<5: tutorial=5
	if cash>=45000000: message+=" | Цель достигнута: Ferrari доступна!"
	save_game()
	page(true)
var sound_player:AudioStreamPlayer
var sound_cache:Dictionary={}
func play_effect(freq:float=660.0):
	if not is_instance_valid(sound_player):
		sound_player=AudioStreamPlayer.new()
		sound_player.volume_db=-10.0
		add_child(sound_player)
	if not sound_cache.has(0):
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=44100
		var bytes=PackedByteArray()
		bytes.resize(1320)
		var rng=RandomNumberGenerator.new()
		rng.seed=451
		var previous:float=0.0
		for i in range(660):
			var t:float=float(i)/44100.0
			var noise:float=rng.randf_range(-1.0,1.0)
			var sample:float=(noise-previous*0.65)*exp(-t*420.0)*10000.0
			previous=noise
			bytes.encode_s16(i*2,int(sample))
		wav.data=bytes
		sound_cache[0]=wav
	sound_player.stream=sound_cache[0]
	sound_player.play()

func mentor_speak(words:String):
	var voices=DisplayServer.tts_get_voices_for_language("ru")
	if not voices.is_empty():
		DisplayServer.tts_speak(words,voices[0],80,0.85,0.9)
func animate_page():
	root.modulate.a=0.0
	create_tween().tween_property(root,"modulate:a",1.0,0.18)

func jobs_page():
	screen_accent=Color("f5b85b")
	new_screen()
	var work=scrolling(root)
	label(work,"Подработки",32)
	label(work,"Баланс: %d руб."%cash,26)
	var hint=label(work,"Даже без денег можно заработать на следующую сделку. Заказы ограничены, выполнение занимает несколько часов.",20)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not active_job.is_empty():
		label(work,"Заказ выполняется. Осталось %d мин."%maxi(0,int(active_job.end)-absolute_minute()),22)
		btn(work,"Ускорить до завершения",func(): advance_minutes(maxi(0,int(active_job.get("end",absolute_minute()))-absolute_minute())); jobs_page())
	elif job_day==day:
		label(work,"Сегодня новых заказов нет.",22)
	job_card(work,"Подбор автомобиля","Найти подходящий автомобиль для клиента.",5000)
	job_card(work,"Перегон автомобиля","Доставить машину заказчику.",3500)
	job_card(work,"Предпродажная подготовка","Подготовить автомобиль к показу.",2000)
	btn(root,"Назад",func(): page(false))
func complete_job(reward:int):
	if not active_job.is_empty() or job_day==day:
		return
	var duration:int=180 if reward==2000 else (480 if reward==3500 else 720)
	active_job={"reward":reward,"end":absolute_minute()+duration}
	job_day=day
	save_game()
	jobs_page()

func delivery_cost(item:Dictionary)->int:
	var origin=str(item.get("city",city))
	if origin==city: return 0
	var a=cities_list.find(origin)
	var b=cities_list.find(city)
	if a<0 or b<0: return 15000
	return int(road_estimates[a][b]*12+1500)
func plates_page():
	screen_accent=Color("a993f5")
	new_screen()
	label(root,"Госномера и МРЭО",28)
	label(root,"Баланс: %d руб."%cash,24)
	var scroll=ScrollContainer.new()
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus=false
	scroll.clip_contents=true
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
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
	var offer_card=surface(list)
	muted(offer_card,"ПРЕДЛОЖЕНИЕ РЫНКА")
	plate_preview(offer_card,str(plate_offer.number))
	label(offer_card,money(int(plate_offer.price)),30)
	primary(offer_card,"Приобрести номер",purchase_plate)
	for plate in plates:
		var saved_card=surface(list)
		muted(saved_card,"НА СОХРАНЕНИИ")
		plate_preview(saved_card,str(plate.number))
		var cost:int=int(plate.price)+int(plate.get("fees",0))
		var offer:int=int(plate.get("market_offer",int(plate.price*0.85)))
		stat_line(saved_card,"Приобретение",money(int(plate.price)))
		stat_line(saved_card,"Расходы",money(int(plate.get("fees",0))))
		stat_line(saved_card,"Себестоимость",money(cost))
		stat_line(saved_card,"Предложение",money(offer))
		stat_line(saved_card,"Прибыль / убыток",money(offer-cost))
		var sale_button=btn(saved_card,"Продать за "+money(offer),func(): sell_plate(plate))
		sale_button.disabled=absolute_minute()<int(plate.get("available_at",0))
	btn(root,"Назад",func(): page(false))
func purchase_plate():
	if cash<plate_offer.price: return
	for plate in plates:
		if plate.number==plate_offer.number: return
	for item in garage:
		if item.get("plate","")==plate_offer.number: return
	cash-=int(plate_offer.price)
	var purchased:Dictionary=plate_offer.duplicate()
	purchased["market_offer"]=int(float(purchased.price)*randf_range(0.75,1.20))
	purchased["fees"]=0
	purchased["available_at"]=absolute_minute()+1440
	plates.append(purchased)
	plate_offer={}
	save_game()
	plates_page()
func sell_plate(plate:Dictionary):
	if not plates.has(plate) or absolute_minute()<int(plate.get("available_at",0)): return
	cash+=int(plate.get("market_offer",int(plate.price*0.85)))
	plates.erase(plate)
	save_game()
	plates_page()
func assign_plate_page():
	new_screen()
	label(root,"МРЭО • госпошлина 3000 руб.",22)
	if selected.has("plate"): plate_preview(root,str(selected.plate))
	var available=scrolling(root)
	for plate in plates:
		var plate_card=surface(available)
		plate_preview(plate_card,str(plate.number))
		btn(plate_card,"Установить номер",func(): assign_plate(plate))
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
	screen_accent=Color("f45b69")
	new_screen()
	var content=scrolling(root)
	muted(content,"ГЛАВА 01  /  ГЛАВНАЯ ЦЕЛЬ")
	var hero=surface(content,"2b2029")
	vehicle_photo(hero,{"name":"Ferrari 296 GTB"},true)
	label(hero,"Ferrari 296 GTB",36)
	muted(hero,"Тачка невозврата")
	label(hero,money(45000000),34)
	var progress=surface(content)
	label(progress,"Путь к мечте",26)
	var bar=ProgressBar.new()
	bar.max_value=45000000
	bar.value=cash
	bar.custom_minimum_size.y=22
	progress.add_child(bar)
	stat_line(progress,"Накоплено",money(cash))
	stat_line(progress,"Осталось",money(maxi(0,45000000-cash)))
	for milestone in [500000,2000000,5000000,15000000,45000000]:
		stat_line(progress,"Достигнуто" if cash>=milestone else "Следующая отметка",money(milestone))
	if ferrari_bought:
		label(content,"Кампания завершена. Свободная игра.",24)
	else:
		primary(content,"Купить Ferrari",purchase_ferrari)
	btn(root,"Назад",business_page)
func purchase_ferrari():
	if ferrari_bought or cash<45000000: return
	cash-=45000000
	ferrari_bought=true
	first_year_win=day<=365
	garage.append({"name":"Ferrari 296 GTB","price":45000000,"condition":100,"mileage":0,"inspected":true,"cost":45000000,"city":city})
	message="Тачка невозврата! Кампания завершена. Свободная игра."
	save_game()
	mentor_speak(message)
	page(true)

func vehicle_photo(parent:Node,item:Dictionary,full:bool):
	var key=str(item.name).replace("ВАЗ ","LADA ")
	var photos:Array=photo_index.get(key,[])
	if photos.is_empty():
		var placeholder=surface(parent,"111722")
		var symbol=label(placeholder,"◇",42)
		symbol.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var notice=muted(placeholder,"Фото пока недоступно",15)
		notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		return
	var image=TextureRect.new()
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.custom_minimum_size.y=270 if full else 205
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(image)
	var position=[0]
	var credit=Label.new()
	credit.mouse_filter=Control.MOUSE_FILTER_IGNORE
	credit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	credit.add_theme_font_size_override("font_size",12)
	parent.add_child(credit)
	var update=func():
		var photo:Dictionary=photos[position[0]]
		if ResourceLoader.exists(photo.path): image.texture=load(photo.path)
		credit.text=str(photo.author)+" • "+str(photo.license)+" • WebP / resize"
		credit.tooltip_text=str(photo.source)+"\n"+str(photo.license_url)
	update.call()
	if full:
		btn(parent,"Следующее фото",func(): position[0]=(position[0]+1)%photos.size(); update.call())
		btn(parent,"Источник и лицензия",func(): OS.shell_open(str(photos[position[0]].source)))

func ui_style(fill:String,edge:String,radius:int=14)->StyleBoxFlat:
	var st=StyleBoxFlat.new()
	st.bg_color=Color(fill)
	st.border_color=Color(edge)
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left=12
	st.content_margin_right=12
	st.content_margin_top=8
	st.content_margin_bottom=8
	return st
func build_theme()->Theme:
	var th=Theme.new()
	th.default_font_size=19
	for kind in ["Button","OptionButton"]:
		th.set_stylebox("normal",kind,ui_style("202938","354052"))
		th.set_stylebox("hover",kind,ui_style("303c50","53637a"))
		th.set_stylebox("pressed",kind,ui_style("a52b40","ed6574"))
		th.set_stylebox("focus",kind,ui_style("253044","e95a6d"))
		th.set_stylebox("disabled",kind,ui_style("151a23","252c38"))
		th.set_color("font_color",kind,Color("f4f6fb"))
	th.set_stylebox("normal","LineEdit",ui_style("101722","354052"))
	th.set_stylebox("focus","LineEdit",ui_style("101722","e95a6d"))
	th.set_color("font_color","LineEdit",Color("f4f6fb"))
	th.set_color("font_placeholder_color","LineEdit",Color("8793a7"))
	th.set_stylebox("background","ProgressBar",ui_style("303949","303949",5))
	th.set_stylebox("fill","ProgressBar",ui_style("e34b60","e34b60",5))
	th.set_stylebox("scroll","VScrollBar",ui_style("101722","101722",4))
	th.set_stylebox("grabber","VScrollBar",ui_style("53637a","53637a",4))
	th.set_constant("separation","HBoxContainer",8)
	th.set_constant("separation","VBoxContainer",10)
	return th

func job_card(parent:Node,heading:String,description:String,reward:int):
	var card=surface(parent,"352b20")
	muted(card,"ЗАКАЗ • %d Ч."%(3 if reward==2000 else (8 if reward==3500 else 12)))
	label(card,heading,25)
	muted(card,description,19)
	var pay=label(card,money(reward),28)
	pay.modulate=Color("83e6b1")
	var accept=btn(card,"Принять заказ",func(): complete_job(reward))
	accept.disabled=not active_job.is_empty() or job_day==day

func estimated_market_base(brand:String)->int:
	# Gameplay balancing estimates, not real market quotations.
	match brand.to_lower():
		"lada","газ","уаз": return 230000
		"ferrari","lamborghini","bentley","rolls-royce": return 22000000
		"porsche","maserati": return 6500000
		"bmw","mercedes-benz","audi","lexus": return 2200000
		"haval","geely","chery","exeed","tank": return 1900000
		"toyota","honda","mazda","nissan": return 850000
		_: return 650000

func ensure_parts(item:Dictionary):
	if item.has("parts"): return
	var parts={}
	for part in ["Двигатель","Коробка передач","Подвеска","Кузов","Электрика"]:
		parts[part]=clampi(int(item.condition)+randi_range(-12,12),10,100)
	item["parts"]=parts
	recalculate_condition(item)
	save_game()
func recalculate_condition(item:Dictionary):
	var total=0
	for part in item.parts: total+=int(item.parts[part])
	item.condition=roundi(float(total)/maxi(1,item.parts.size()))
func part_meter(parent:Node,part:String,value:int):
	stat_line(parent,part,"%d%%"%value)
	var meter=ProgressBar.new()
	meter.max_value=100
	meter.value=value
	meter.show_percentage=false
	meter.custom_minimum_size.y=8
	var color="e45c65" if value<50 else ("e5b75e" if value<80 else "70cf9c")
	meter.add_theme_stylebox_override("fill",ui_style(color,color,4))
	parent.add_child(meter)
func part_cost(part:String)->int:
	var base=int({"Двигатель":18000,"Коробка передач":14000,"Подвеска":6500,"Кузов":9000,"Электрика":4500}.get(part,8000))
	return maxi(1000,roundi(base*clampf(float(selected.price)/150000.0,0.7,12.0)*float(100-int(selected.parts[part]))/50.0))
func service_page():
	screen_accent=Color("f5b85b")
	new_screen()
	var content=scrolling(root)
	label(content,"Автосервис",34)
	muted(content,selected.name)
	var wallet=surface(content)
	stat_line(wallet,"Баланс",money(cash))
	stat_line(wallet,"Вложено",money(int(selected.cost)))
	ensure_parts(selected)
	for part in selected.parts:
		var card=surface(content)
		var value=int(selected.parts[part])
		part_meter(card,part,value)
		if value>=100:
			muted(card,"Ремонт не требуется")
			continue
		var cost=part_cost(part)
		stat_line(card,"Восстановление до 100%",money(cost))
		var benefit=roundi(float(selected.price)*(100-value)/500.0)
		stat_line(card,"Прирост оценки продажи",money(benefit))
		if cash>=cost:
			primary(card,"Выполнить ремонт",func(): repair_part(part,cost))
		else: muted(card,"Недостаточно средств")
	btn(root,"Вернуться в гараж",func(): detail_page(selected))
func repair_part(part:String,cost:int):
	if not garage.has(selected) or cash<cost or int(selected.parts[part])>=100: return
	cash-=cost
	advance_time(4)
	selected.cost+=cost
	selected.parts[part]=100
	recalculate_condition(selected)
	if tutorial==3: tutorial=4
	message="Ремонт выполнен: "+part
	save_game()
	service_page()

func listing_page():
	screen_accent=Color("4fc8a1")
	new_screen()
	var content=scrolling(root)
	label(content,"Продажа автомобиля",32)
	var card=surface(content)
	vehicle_photo(card,selected,false)
	label(card,selected.name,26)
	stat_line(card,"Себестоимость",money(int(selected.cost)))
	stat_line(card,"Оценка рынка",money(sale_price()))
	if not selected.has("listing"):
		var price=SpinBox.new()
		price.min_value=1000
		price.max_value=200000000
		price.step=1000
		price.value=sale_price()
		price.custom_minimum_size.y=56
		card.add_child(price)
		muted(card,"Чем выше цена относительно рынка, тем дольше поиск покупателя.")
		primary(card,"Опубликовать объявление",func():
			selected["listing"]={"ask":int(price.value),"offer":0,"days":0}
			save_game()
			listing_page())
	else:
		var listing:Dictionary=selected.listing
		stat_line(card,"Цена объявления",money(int(listing.ask)))
		stat_line(card,"Дней в продаже",str(int(listing.days)))
		if int(listing.offer)>0:
			var buyer=surface(content,"263246")
			muted(buyer,"СООБЩЕНИЕ ПОКУПАТЕЛЯ")
			label(buyer,"Здравствуйте! Готов купить за "+money(int(listing.offer)),22)
			stat_line(buyer,"Результат сделки",money(int(listing.offer)-int(selected.cost)))
			primary(buyer,"Принять предложение",sell)
			btn(buyer,"Отказаться",func():
				listing.offer=0
				save_game()
				listing_page())
		else:
			muted(card,"Ожидаем покупателя")
			primary(card,"Подождать один день",func():
				day+=1
				advance_listings()
				save_game()
				listing_page())
		btn(card,"Снять объявление",func():
			selected.erase("listing")
			save_game()
			listing_page())
	btn(root,"Назад в гараж",func(): detail_page(selected))
func advance_listings():
	for car in garage:
		if not car.has("listing"): continue
		var listing:Dictionary=car.listing
		listing.days=int(listing.days)+1
		if int(listing.offer)>0: continue
		var estimate=float(market_value(car))
		var ratio=float(listing.ask)/maxf(1.0,estimate)
		if randf()<clampf(0.65/ratio/ratio,0.08,0.95):
			listing.offer=roundi(minf(float(listing.ask),estimate*randf_range(0.85,1.08))/1000.0)*1000

func plate_preview(parent:Node,number:String):
	var parts=number.split(" ",false)
	var plate=PanelContainer.new()
	plate.custom_minimum_size.y=82
	var st=ui_style("f5f5f1","161616",8)
	st.set_border_width_all(3)
	plate.add_theme_stylebox_override("panel",st)
	parent.add_child(plate)
	var line=HBoxContainer.new()
	plate.add_child(line)
	var main=Label.new()
	main.text=" ".join(parts.slice(0,parts.size()-1)) if parts.size()>1 else number
	main.add_theme_color_override("font_color",Color("101010"))
	main.add_theme_font_size_override("font_size",34)
	main.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	main.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(main)
	var sep=VSeparator.new()
	line.add_child(sep)
	var region=VBoxContainer.new()
	region.custom_minimum_size.x=70
	region.add_theme_constant_override("separation",0)
	line.add_child(region)
	var code=label(region,parts[parts.size()-1] if parts.size()>1 else "",28)
	code.add_theme_color_override("font_color",Color("101010"))
	code.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var bottom=HBoxContainer.new()
	region.add_child(bottom)
	var rus=label(bottom,"RUS",13)
	rus.add_theme_color_override("font_color",Color("101010"))
	var flag=VBoxContainer.new()
	flag.add_theme_constant_override("separation",0)
	bottom.add_child(flag)
	for shade in ["ffffff","1645a5","dc2935"]:
		var stripe=ColorRect.new()
		stripe.color=Color(shade)
		stripe.custom_minimum_size=Vector2(24,5)
		flag.add_child(stripe)

func _draw():
	var bounds=get_rect().size
	draw_rect(Rect2(Vector2.ZERO,bounds),Color("0c1017"))
	for i in range(48):
		var t=float(i)/48.0
		var tint=screen_accent
		tint.a=0.16*pow(1.0-t,2.0)
		draw_rect(Rect2(0,t*bounds.y*0.65,bounds.x,bounds.y*0.65/48.0+1),tint)
	for i in range(9):
		var x=float(i)*80.0
		draw_line(Vector2(x,0),Vector2(x-180,230),Color(1,1,1,0.025),1.0,true)
	draw_rect(Rect2(0,0,bounds.x,4),screen_accent)

func search_catalog():
	affordable_only=false
	favorites_only=false
	var term=query.to_lower().strip_edges()
	if term.is_empty():
		page(false)
		return
	var existing=0
	for car in market:
		if str(car.name).to_lower().contains(term): existing+=1
	if existing==0:
		var added=0
		for entry in catalog:
			var model_name=str(entry.brand)+" "+str(entry.model)
			if not model_name.to_lower().contains(term): continue
			for i in range(2):
				market.append({"name":model_name,"city":city if i==0 else cities_list.pick_random(),"price":int(estimated_market_base(str(entry.brand))*randf_range(0.72,1.45)),"condition":randi_range(35,85),"mileage":randi_range(120000,280000),"inspected":false,"cost":0,"color":randf()})
			added+=1
			if added>=8: break
	save_game()
	page(false)

func advance_time(hours:int):
	advance_minutes(hours*60)

func market_value(car:Dictionary)->int:
	var reference=float(car.get("reference_price",car.price))
	return roundi(reference*(0.65+float(car.condition)/100.0)/1000.0)*1000

func career_hub():
	screen_accent=Color("f5b85b")
	new_screen()
	var content=scrolling(root)
	label(content,"Моя карьера",32)
	var overview=surface(content,"303343")
	var profit:int=0
	for deal in deals:
		profit+=int(deal.revenue)-int(deal.cost)
	stat_line(overview,"Закрыто сделок",str(deals.size()))
	stat_line(overview,"Чистый результат",money(profit))
	stat_line(overview,"Репутация",str(reputation))
	primary(overview,"Цель: Ferrari 296 GTB",ferrari_page)
	label(content,"История сделок",25)
	if deals.is_empty(): muted(content,"Здесь появится первая продажа.")
	for deal in deals:
		var card=surface(content,"243142")
		label(card,str(deal.name),24)
		muted(card,"День %d"%int(deal.day))
		stat_line(card,"Вложения",money(int(deal.cost)))
		stat_line(card,"Выручка",money(int(deal.revenue)))
		stat_line(card,"Результат",money(int(deal.revenue)-int(deal.cost)))
	btn(root,"На авторынок",func(): page(false))

func configure_scroll_child(node:Node):
	if node is Container and not node is ScrollContainer:
		node.mouse_filter=Control.MOUSE_FILTER_PASS
	elif node is TextureRect or node is Label or node is ProgressBar:
		node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	elif node is Button and not node is OptionButton:
		node.mouse_filter=Control.MOUSE_FILTER_PASS
		node.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE

func absolute_minute()->int:
	return (day-1)*1440+hour*60+minute

func calendar_text()->String:
	var months=["янв","фев","мар","апр","май","июн","июл","авг","сен","окт","ноя","дек"]
	var lengths=[31,28,31,30,31,30,31,31,30,31,30,31]
	var d:int=(day-1)%365
	var m:int=0
	while d>=lengths[m]:
		d-=lengths[m]
		m+=1
	return "%d %s • %02d:%02d | %d д. до цели"%[d+1,months[m],hour,minute,maxi(0,366-day)]

func _process(delta:float):
	if city.is_empty(): return
	clock_fraction+=delta*time_speed
	if clock_fraction>=1.0:
		var elapsed:int=int(clock_fraction)
		clock_fraction-=elapsed
		advance_minutes(elapsed)
	if is_instance_valid(clock_label):
		clock_label.text=calendar_text()

func advance_minutes(amount:int):
	var previous_day:int=day
	var total:int=absolute_minute()+maxi(0,amount)
	day=total/1440+1
	hour=(total%1440)/60
	minute=total%60
	for i in range(previous_day,day):
		advance_listings()
	if not active_job.is_empty() and total>=int(active_job.end):
		var reward:int=int(active_job.reward)
		active_job={}
		cash+=reward
		jobs_done+=1
		message="Заказ завершён: "+money(reward)
		save_game()
	if previous_day!=day or minute%15==0:
		save_game()
