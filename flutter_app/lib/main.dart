import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner:false, home: Game()));
class Game extends StatefulWidget {
 const Game({super.key});
 @override State<Game> createState()=>_GameState();
}
class _GameState extends State<Game> with WidgetsBindingObserver {
 bool foreground=true;
 int speed=1;
 int get capital=>cash+garage.fold<int>(0,(sum,c)=>sum+estimate(c))+(won?45000000:0);
 @override void didChangeAppLifecycleState(AppLifecycleState state){foreground=state==AppLifecycleState.resumed;if(!foreground&&ready)save();}
 final rng=Random();
 Map<String,dynamic> photos={};
 List<dynamic> pictures(Map<String,dynamic> c){String norm(String v)=>v.toLowerCase().replaceAll('лада','lada').replaceAll('mercedes-benz','mercedes').replaceAll(RegExp(r'[^a-zа-я0-9]'),'');final name=norm(c['name'].toString());return photos.entries.where((e)=>norm(e.key)==name).expand((e)=>e.value as List).toList();}
 Widget photo(Map<String,dynamic> c,{int index=0}){final list=pictures(c);if(list.isEmpty)return const Center(child:Icon(Icons.directions_car_filled,size:78,color:Colors.white54));final item=list[index];return Image.asset('assets/photos/'+item['path'].toString().split('/').last,fit:BoxFit.cover,width:double.infinity,errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image)));}
 Widget gallery(Map<String,dynamic> c){final list=pictures(c);return Column(children:[SizedBox(height:220,child:list.isEmpty?photo(c):PageView.builder(itemCount:list.length,itemBuilder:(_,i)=>photo(c,index:i))),if(list.isNotEmpty)ExpansionTile(title:Text('Фотографии: ${list.length} • авторство'),children:list.map((p)=>ListTile(title:Text(p['author']??''),subtitle:Text('${p['license']}\n${p['source']}\n${p['license_url']}\n${p['changes']}'))).toList())]);}
 int cash=150000, minutes=540, tab=0, serial=0, lastJob=-2;
 bool ready=false, won=false, affordable=false, favorites=false;
 String query='';
 int reputation=50, capacity=5;
 int employees=0;
 int get repairSlots=>1+employees;
 int get activeRepairs=>tasks.where((t)=>t['kind']=='repair').length;
 final partNames=['Двигатель','КПП','Подвеска','Кузов','Салон'];
 Map<String,dynamic> parts(Map<String,dynamic> c)=>Map<String,dynamic>.from(c['parts']??{for(final name in partNames)name:c['condition']});
 int repairCost(Map<String,dynamic> c,String name)=>max(500,((c['value'] as int)*(100-(parts(c)[name] as int))/100*(name=='Двигатель' ? 0.22 : name=='КПП' ? 0.16 : 0.09)).round());
 int lastRefresh=-180;
 List<Map<String,dynamic>> market=[], garage=[], ledger=[], tasks=[];
 Timer? timer;
 final models=['Лада 2114','Лада Калина','Daewoo Nexia','Renault Logan','Ford Focus','Toyota Corolla','Hyundai Solaris','Kia Rio','Haval Jolion','Toyota Camry','BMW 5','Mercedes E'];
 final prices=[95000,120000,135000,220000,400000,650000,850000,900000,1800000,2200000,3500000,4500000];
 String rub(int n)=>'${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'),(_)=>' ')} ₽';
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);load();}
 Future<void> load() async {
 try{photos=Map<String,dynamic>.from(jsonDecode(await rootBundle.loadString('assets/photos/index.json')));}catch(_){}
 final p=await SharedPreferences.getInstance();
 final raw=p.getString('business_v1');
 if(raw!=null){try{final d=jsonDecode(raw);cash=d['cash'];minutes=d['minutes'];serial=d['serial'];lastJob=d['lastJob'];won=d['won'];reputation=d['reputation']??50;capacity=d['capacity']??5;employees=d['employees']??0;lastRefresh=d['lastRefresh']??-180;market=List<Map<String,dynamic>>.from(d['market']);garage=List<Map<String,dynamic>>.from(d['garage']);ledger=List<Map<String,dynamic>>.from(d['ledger']);tasks=List<Map<String,dynamic>>.from(d['tasks']);}catch(_){}}
 if(!mounted)return;
 setState((){ready=true;if(market.isEmpty)refresh();});
 timer=Timer.periodic(const Duration(seconds:1),(_){if(mounted&&foreground){setState(()=>advance(speed));if(minutes%15==0)save();}});
 }
 @override void dispose(){timer?.cancel();WidgetsBinding.instance.removeObserver(this);super.dispose();}
 Future<void> save() async {final p=await SharedPreferences.getInstance();await p.setString('business_v1',jsonEncode({'cash':cash,'minutes':minutes,'serial':serial,'lastJob':lastJob,'won':won,'reputation':reputation,'capacity':capacity,'employees':employees,'lastRefresh':lastRefresh,'market':market,'garage':garage,'ledger':ledger,'tasks':tasks}));}
 void refresh(){lastRefresh=minutes;market=market.where((c)=>c['favorite']==true||c['meeting']!=null||c['bid']!=null).toList();for(int i=market.length;i<18;i++){final eligible=List<int>.generate(models.length,(i)=>i).where((i)=>prices[i]<=max(220000,cash*2)).toList();final k=eligible[rng.nextInt(eligible.length)];final value=prices[k];final condition=45+rng.nextInt(51);market.add({'auction':i%5==4,'id':++serial,'name':models[k],'value':value,'price':(value*(.48+condition*.004+rng.nextDouble()*.16)).round(),'condition':condition,'parts':{for(final name in partNames)name:(condition+rng.nextInt(25)-12).clamp(10,100).toInt()},'known':false,'cost':0,'listed':false,'year':2004+rng.nextInt(20),'mileage':45000+rng.nextInt(220000),'seller':['Алексей','Дмитрий','Сергей','Анна'][rng.nextInt(4)],'floor':(value*(.44+condition*.004)).round(),'favorite':false});}}
 void entry(String name,int amount){ledger.insert(0,{'name':name,'amount':amount,'minute':minutes});cash+=amount;}
 void advance(int n){final oldDay=minutes~/1440;minutes+=n;for(int d=oldDay;d<minutes~/1440;d++){if(employees>0)entry('Зарплата сотрудников',-employees*1800);if(garage.length>2){for(final c in garage.skip(2)){entry('Хранение ${c['name']}',-600);c['cost']+=600;}}}for(final c in market){if(c['meeting']!=null&&minutes>(c['meeting'] as int)+120&&c['known']!=true){c.remove('meeting');reputation=max(0,reputation-2);}}for(final t in List<Map<String,dynamic>>.from(tasks)){if(t['end']>minutes)continue;tasks.remove(t);if(t['kind']=='auction'){final found=market.where((c)=>c['id']==t['id']);final bid=t['reward'] as int;if(found.isEmpty){entry('Возврат ставки',bid);continue;}final c=found.first;c.remove('bid');if(garage.length<capacity&&rng.nextDouble()<.55){c['cost']=bid;c['known']=true;garage.add(c);market.remove(c);ledger.insert(0,{'name':'Выигран аукцион: ${c['name']}','amount':0,'minute':minutes});}else{entry('Возврат ставки',bid);c['auctionResult']='Торги завершены: лот не получен.';}}else if(t['kind']=='job'){entry('Оплата заказа',t['reward']);}else{final found=garage.where((c)=>c['id']==t['id']);if(found.isEmpty)continue;final c=found.first;if(t['kind']=='repair'){if(t['part']!=null){final ps=parts(c);ps[t['part'] as String]=100;c['parts']=ps;c['condition']=(ps.values.fold<int>(0,(sum,v)=>sum+(v as int))/ps.length).round();}else{c['condition']=min<int>(100,(c['condition'] as int)+25);}c['busy']=false;}else if(t['kind']=='sale'){entry('Продажа ${c['name']}',t['reward']);ledger.first['profit']=(t['reward'] as int)-(c['cost'] as int);reputation=min(100,reputation+1);garage.remove(c);}}} }
 void act(VoidCallback f){HapticFeedback.selectionClick();setState(f);save();}
 Widget panel(Widget child)=>Card(color:const Color(0xff192332),margin:const EdgeInsets.only(bottom:12),child:Padding(padding:const EdgeInsets.all(16),child:child));
 Widget action(String label,VoidCallback? f)=>FilledButton(onPressed:f,child:Text(label));
 int estimate(Map<String,dynamic> c)=>(c['value']*(.55+c['condition']*.005)).round();
 Widget car(Map<String,dynamic> c,bool owned)=>panel(InkWell(onTap:()=>details(c,owned),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 Container(height:190,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff30485c),Color(0xff101923)]),borderRadius:BorderRadius.circular(14)),child:Stack(children:[Positioned.fill(child:ClipRRect(borderRadius:BorderRadius.circular(14),child:photo(c))),if(!owned)Positioned(right:4,top:4,child:IconButton(icon:Icon(c['favorite']==true?Icons.favorite:Icons.favorite_border,color:Colors.redAccent),onPressed:()=>act(()=>c['favorite']=c['favorite']!=true)))])),
 const SizedBox(height:12),Text(rub(owned?c['cost']:c['price']),style:const TextStyle(fontSize:26,fontWeight:FontWeight.w800,color:Colors.tealAccent)),
 Text(c['name'],style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
 Text("${c['year']??'—'} г. • ${c['mileage']??'—'} км",style:const TextStyle(color:Colors.white60)),
 if(owned)Text('Ожидаемая прибыль: ${rub(estimate(c)-(c['cost'] as int))}'),
 if(!owned&&c['auction']==true)const Text('Аукцион',style:TextStyle(color:Colors.amber)),Text(owned?(c['listed']==true?'На продаже':c['busy']==true?'В сервисе':'В гараже'):(c['known']==true?'Осмотрен':'Частный продавец')),
 const Align(alignment:Alignment.centerRight,child:Icon(Icons.arrow_forward))
 ])));
 Future<void> details(Map<String,dynamic> c,bool owned) async {
 await showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,backgroundColor:const Color(0xff192332),builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>Padding(padding:EdgeInsets.only(bottom:MediaQuery.of(ctx).viewInsets.bottom),child:FractionallySizedBox(heightFactor:.88,child:ListView(padding:const EdgeInsets.all(20),children:[
 gallery(c),
 Text(c['name'],style:const TextStyle(fontSize:30,fontWeight:FontWeight.bold)),
 Text(rub(owned?c['cost']:c['price']),style:const TextStyle(fontSize:28,color:Colors.tealAccent)),
 Text('Рыночная оценка: ${rub(c['value'])}'),
 if(!owned)...[
 if(c['auction']==true)panel(Column(children:[const Text('Закрытый аукцион'),Text('Минимальная ставка: ${rub(c['price'])}'),Text(c['auctionResult']??'Ставка резервируется до завершения торгов.'),action('Ставка · ${rub((c['price']*1.05).round())}',c['bid']!=null||c['auctionResult']!=null||cash<(c['price']*1.05).round()||garage.length>=capacity?null:()=>{act((){final bid=(c['price']*1.05).round();entry('Резерв ставки',-bid);c['bid']=bid;tasks.add({'kind':'auction','id':c['id'],'end':minutes+180,'reward':bid});}),local((){})})])),
 if(c['auction']!=true)...[
 const Divider(),Text('Продавец: ${c['seller']??'Владелец'}'),
 const Text('Переписка',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
 for(final m in (c['chat'] as List? ?? [])) Align(alignment:m['mine']==true?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.symmetric(vertical:4),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:m['mine']==true?const Color(0xff17685d):const Color(0xff304052),borderRadius:BorderRadius.circular(14)),child:Text(m['text'].toString()))),
 Text(c['reply']??'Здравствуйте! Автомобиль в продаже.'),
 Wrap(spacing:8,children:[for(final q in ['Причина продажи?','Есть ДТП?','Что требует ремонта?']) OutlinedButton(onPressed:()=>{act((){final chat=(c['chat'] as List? ?? []);if(chat.any((m)=>m['text']==q))return;chat.add({'mine':true,'text':q});chat.add({'mine':false,'text':q=='Причина продажи?'?'Нужны деньги на другую машину.':q=='Есть ДТП?'?(parts(c)['Кузов']<65?'Были кузовные работы.':'Серьёзных ДТП не было.'):(parts(c)['Двигатель']<60?'Двигатель стоит проверить.':'Лучше посмотреть при встрече.')});c['chat']=chat;advance(5);}),local((){})},child:Text(q))]),
 TextFormField(initialValue:(c['price']*.95).round().toString(),keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Ваше предложение, ₽'),onChanged:(v)=>c['offer']=int.tryParse(v)),

 action('Отправить предложение', (c['offers']??0)>=3?null:()=>{act((){final offer=(c['offer']??(c['price']*.95).round()) as int;if(offer<=0||offer>c['price'])return;c['offers']=(c['offers']??0)+1;final chat=(c['chat'] as List? ?? []);chat.add({'mine':true,'text':'Предлагаю ${rub(offer)}'});c['chat']=chat;advance(15);if(offer>=(c['floor']??c['price'])&&rng.nextInt(100)<75){c['price']=offer;c['reply']='Договорились.';}else{c['reply']='Нет, пока не готов уступить.';if(offer<c['floor']*.8)reputation=max(0,reputation-2);}chat.add({'mine':false,'text':c['reply']});}),local((){})}),
 action('Назначить встречу через час',c['meeting']!=null||c['known']==true?null:()=>{act(()=>c['meeting']=minutes+60),local((){})}),
 if(c['meeting']!=null)Text('До встречи: ${max(0,(c['meeting'] as int)-minutes)} мин'),
 action('Прибыть на встречу',c['meeting']==null||minutes>=(c['meeting'] as int)?null:()=>{act(()=>advance((c['meeting'] as int)-minutes)),local((){})}),
 action('Диагностика · 500 ₽',c['known']==true||cash<500||c['meeting']==null||minutes<(c['meeting'] as int)?null:()=>{act((){entry('Диагностика',-500);c['known']=true;c['cost']=500;advance(45);}),local((){})}),
 if(c['known']==true)...[Text('Состояние: ${c['condition']}% • Оценка ${rub(estimate(c))}'),for(final name in partNames)Text('$name: ${parts(c)[name]}%')],
 action('Купить автомобиль',cash<c['price']||c['known']!=true||!market.contains(c)||garage.length>=capacity?null:(){act((){entry('Покупка ${c['name']}',-c['price']);c['cost']+=c['price'];market.remove(c);garage.add(c);advance(30);});Navigator.pop(ctx);}),
 ]
 ]else...[
 Text('Состояние: ${c['condition']}%'),Text('Себестоимость: ${rub(c['cost'])}'),Text('Ожидаемая прибыль: ${rub(estimate(c)-(c['cost'] as int))}'),
 const Divider(),const Text('Диагностика узлов',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
 for(final name in partNames) ...[
 Row(children:[Expanded(child:Text(name)),Text('${parts(c)[name]}%')]),
 LinearProgressIndicator(value:(parts(c)[name] as int)/100,color:(parts(c)[name] as int)<55?Colors.orange:Colors.tealAccent),
 action('Восстановить · ${rub(repairCost(c,name))} · ${name=='Двигатель'?24:name=='КПП'?16:6} ч',c['busy']==true||c['listed']==true||!garage.contains(c)||activeRepairs>=repairSlots||parts(c)[name]==100||cash<repairCost(c,name)?null:()=>{act((){final cost=repairCost(c,name);entry('Ремонт: $name',-cost);c['cost']+=cost;c['busy']=true;tasks.add({'kind':'repair','part':name,'id':c['id'],'end':minutes+(name=='Двигатель'?1440:name=='КПП'?960:360)});}),local((){})}),
 ],

 if(c['listed']!=true&&c['busy']!=true)TextFormField(initialValue:(c['ask']??estimate(c)).toString(),keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Цена объявления, ₽'),onChanged:(v){final n=int.tryParse(v);if(n!=null&&n>0&&n<=1000000000)c['ask']=n;}),
 action('Выставить на продажу',c['busy']==true||c['listed']==true?null:(){act((){c['listed']=true;final ask=(c['ask']??estimate(c)) as int;final ratio=ask/max(1,estimate(c));tasks.add({'kind':'sale','id':c['id'],'end':minutes+(720*max(1.0,ratio*ratio)).round()+rng.nextInt(2160),'reward':min(ask,(estimate(c)*(.92+rng.nextDouble()*.12)).round())});});Navigator.pop(ctx);})
 ]
 ])))));
 }
 @override Widget build(BuildContext context){final day=minutes~/1440+1;final date=DateTime(2027,1,1).add(Duration(minutes:minutes));return Theme(data:ThemeData.dark(useMaterial3:true).copyWith(scaffoldBackgroundColor:const Color(0xff0d1520),colorScheme:ColorScheme.fromSeed(seedColor:Colors.teal,brightness:Brightness.dark)),child:Scaffold(appBar:AppBar(title:const Text('LEMON AUTO'),actions:[Padding(padding:const EdgeInsets.all(12),child:Text(rub(cash),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)))]),body:!ready?const Center(child:CircularProgressIndicator()):Column(children:[Padding(padding:const EdgeInsets.all(12),child:Column(children:[Text('${date.day}.${date.month}.${date.year}  ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}  •  Осталось ${max(0,366-day)} дн.'),Text('Капитал: ${rub(capital)} • Репутация: $reputation/100'),LinearProgressIndicator(value:(capital/45000000).clamp(0.0,1.0).toDouble()),Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[action('×$speed',()=>setState(()=>speed=speed==1?5:speed==5?15:speed==15?60:1)),action('+1 час',()=>act(()=>advance(60))),action('+8 часов',()=>act(()=>advance(480)))])])),Expanded(child:ListView(padding:const EdgeInsets.all(16),children:tab==0?[TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Марка или модель',border:OutlineInputBorder())),Wrap(spacing:8,children:[FilterChip(label:const Text('По карману'),selected:affordable,onSelected:(v)=>setState(()=>affordable=v)),FilterChip(label:const Text('Избранное'),selected:favorites,onSelected:(v)=>setState(()=>favorites=v))]),action('Обновить рынок',minutes-lastRefresh<180?null:()=>act(refresh)),...market.where((c)=>c['name'].toString().toLowerCase().contains(query.toLowerCase())&&(!affordable||c['price']<=cash)&&(!favorites||c['favorite']==true)).map((c)=>car(c,false))]:tab==1?[Text('Места: ${garage.length}/$capacity • 2 бесплатных'),action('Расширить гараж +2 места · ${rub(capacity*20000)}',capacity>=25||cash<capacity*20000?null:()=>act((){entry('Расширение гаража',-capacity*20000);capacity+=2;})),...garage.map((c)=>car(c,true))]:tab==2?[panel(Column(children:[const Text('Заказы клиентов'),for(final j in [{'name':'Подготовка','duration':180,'pay':2000},{'name':'Перегон','duration':480,'pay':4500},{'name':'Автоподбор','duration':720,'pay':6500}]) action('${j['name']} · ${rub(j['pay'] as int)}',lastJob>=day-1||tasks.any((t)=>t['kind']=='job')?null:()=>act((){lastJob=day;tasks.add({'kind':'job','end':minutes+(j['duration'] as int),'reward':j['pay']});}))])),panel(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Text('Команда и сервис',style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),Text('Механики: $employees • Посты: $activeRepairs/$repairSlots'),Text('Зарплата: ${rub(employees*1800)} в сутки'),action('Нанять механика · 30 000 ₽',employees>=4||cash<30000?null:()=>act((){entry('Найм механика',-30000);employees++;})),action('Сократить штат',employees==0||activeRepairs>=repairSlots?null:()=>act(()=>employees--))])),...tasks.map((t)=>panel(Text('${t['kind']} · осталось ${max(0,(t['end'] as int)-minutes)} мин'))),panel(action(won?'Ferrari приобретена':'Купить Ferrari · 45 млн ₽',won||cash<45000000?null:()=>act((){entry(day<=365?'Ferrari: цель года выполнена':'Ferrari приобретена',-45000000);won=true;})))]:ledger.map((e)=>panel(Row(children:[Expanded(child:Text(e['name'])),Column(crossAxisAlignment:CrossAxisAlignment.end,children:[Text(rub(e['amount']),style:TextStyle(color:e['amount']>=0?Colors.greenAccent:Colors.redAccent)),if(e['profit']!=null)Text('Прибыль: ${rub(e['profit'])}',style:TextStyle(color:e['profit']>=0?Colors.greenAccent:Colors.redAccent))])]))).toList()))]),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const [NavigationDestination(icon:Icon(Icons.storefront),label:'Рынок'),NavigationDestination(icon:Icon(Icons.garage),label:'Гараж'),NavigationDestination(icon:Icon(Icons.business_center),label:'Бизнес'),NavigationDestination(icon:Icon(Icons.receipt_long),label:'Финансы')])));}
}
