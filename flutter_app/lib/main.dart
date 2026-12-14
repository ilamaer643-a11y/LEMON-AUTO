import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner:false, home: Game()));
class Game extends StatefulWidget {
 const Game({super.key});
 @override State<Game> createState()=>_GameState();
}
class _GameState extends State<Game> {
 final rng=Random();
 int cash=150000, minutes=540, tab=0, serial=0, lastJob=-1;
 bool ready=false, won=false;
 List<Map<String,dynamic>> market=[], garage=[], ledger=[], tasks=[];
 Timer? timer;
 final models=['Лада 2114','Лада Калина','Daewoo Nexia','Renault Logan','Ford Focus','Toyota Corolla','Hyundai Solaris','Kia Rio','Haval Jolion','Toyota Camry','BMW 5','Mercedes E'];
 final prices=[95000,120000,135000,220000,400000,650000,850000,900000,1800000,2200000,3500000,4500000];
 String rub(int n)=>'${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'),(_)=>' ')} ₽';
 @override void initState(){super.initState();load();}
 Future<void> load() async {
 final p=await SharedPreferences.getInstance();
 final raw=p.getString('business_v1');
 if(raw!=null){try{final d=jsonDecode(raw);cash=d['cash'];minutes=d['minutes'];serial=d['serial'];lastJob=d['lastJob'];won=d['won'];market=List<Map<String,dynamic>>.from(d['market']);garage=List<Map<String,dynamic>>.from(d['garage']);ledger=List<Map<String,dynamic>>.from(d['ledger']);tasks=List<Map<String,dynamic>>.from(d['tasks']);}catch(_){}}
 if(!mounted)return;
 setState((){ready=true;if(market.isEmpty)refresh();});
 timer=Timer.periodic(const Duration(seconds:1),(_){if(mounted){setState(()=>advance(1));if(minutes%15==0)save();}});
 }
 @override void dispose(){timer?.cancel();super.dispose();}
 Future<void> save() async {final p=await SharedPreferences.getInstance();await p.setString('business_v1',jsonEncode({'cash':cash,'minutes':minutes,'serial':serial,'lastJob':lastJob,'won':won,'market':market,'garage':garage,'ledger':ledger,'tasks':tasks}));}
 void refresh(){market=[];for(int i=0;i<18;i++){final limit=cash<500000?5:models.length;final k=rng.nextInt(limit);final value=prices[k];final condition=45+rng.nextInt(51);market.add({'id':++serial,'name':models[k],'value':value,'price':(value*(.48+condition*.004+rng.nextDouble()*.16)).round(),'condition':condition,'known':false,'cost':0,'listed':false});}}
 void entry(String name,int amount){ledger.insert(0,{'name':name,'amount':amount,'minute':minutes});cash+=amount;}
 void advance(int n){minutes+=n;for(final t in List<Map<String,dynamic>>.from(tasks)){if(t['end']>minutes)continue;tasks.remove(t);if(t['kind']=='job'){entry('Оплата заказа',t['reward']);}else{final found=garage.where((c)=>c['id']==t['id']);if(found.isEmpty)continue;final c=found.first;if(t['kind']=='repair'){c['condition']=min<int>(100,(c['condition'] as int)+25);c['busy']=false;}else if(t['kind']=='sale'){entry('Продажа ${c['name']}',t['reward']);garage.remove(c);}}} }
 void act(VoidCallback f){setState(f);save();}
 Widget panel(Widget child)=>Card(color:const Color(0xff192332),margin:const EdgeInsets.only(bottom:12),child:Padding(padding:const EdgeInsets.all(16),child:child));
 Widget action(String label,VoidCallback? f)=>FilledButton(onPressed:f,child:Text(label));
 Widget car(Map<String,dynamic> c,bool owned)=>panel(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 Row(children:[const Icon(Icons.directions_car_filled,size:42,color:Colors.tealAccent),const SizedBox(width:12),Expanded(child:Text(c['name'],style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)))]),
 Text(rub(owned?c['cost']:c['price']),style:const TextStyle(fontSize:24,color:Colors.tealAccent)),
 Text(c['known']==true||owned?'Состояние: ${c['condition']}%':'Состояние требует осмотра'),
 if(!owned)...[action('Осмотр · 500 ₽ · 45 мин',c['known']==true||cash<500?null:()=>act((){entry('Осмотр',-500);c['known']=true;c['cost']=500;advance(45);})),action('Купить',cash<c['price']||c['known']!=true?null:()=>act((){entry('Покупка ${c['name']}',-c['price']);c['cost']+=c['price'];market.remove(c);garage.add(c);advance(30);}))],
 if(owned)...[Text('Оценка: ${rub((c['value']*(.55+c['condition']*.005)).round())}'),action('Ремонт · 8% оценки · 8 часов',c['busy']==true||c['listed']==true||c['condition']>=100||cash<(c['value']*.08).round()?null:()=>act((){final cost=(c['value']*.08).round();entry('Ремонт',-cost);c['cost']+=cost;c['busy']=true;tasks.add({'kind':'repair','id':c['id'],'end':minutes+480});})),action('Выставить на продажу',c['busy']==true||c['listed']==true?null:()=>act((){c['listed']=true;tasks.add({'kind':'sale','id':c['id'],'end':minutes+720+rng.nextInt(2160),'reward':(c['value']*(.55+c['condition']*.005)*(.92+rng.nextDouble()*.12)).round()});}))],
 ]));
 @override Widget build(BuildContext context){final day=minutes~/1440+1;final date=DateTime(2027,1,1).add(Duration(minutes:minutes));return Theme(data:ThemeData.dark(useMaterial3:true).copyWith(scaffoldBackgroundColor:const Color(0xff0d1520),colorScheme:ColorScheme.fromSeed(seedColor:Colors.teal,brightness:Brightness.dark)),child:Scaffold(appBar:AppBar(title:const Text('LEMON AUTO'),actions:[Padding(padding:const EdgeInsets.all(12),child:Text(rub(cash),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)))]),body:!ready?const Center(child:CircularProgressIndicator()):Column(children:[Padding(padding:const EdgeInsets.all(12),child:Column(children:[Text('${date.day}.${date.month}.${date.year}  ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}  •  Осталось ${max(0,366-day)} дн.'),LinearProgressIndicator(value:(cash/45000000).clamp(0.0,1.0).toDouble()),Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[action('+1 час',()=>act(()=>advance(60))),action('+8 часов',()=>act(()=>advance(480)))])])),Expanded(child:ListView(padding:const EdgeInsets.all(16),children:tab==0?[action('Обновить рынок · 30 мин',()=>act((){advance(30);refresh();})),...market.map((c)=>car(c,false))]:tab==1?[Text('Автомобилей: ${garage.length}'),...garage.map((c)=>car(c,true))]:tab==2?[panel(Column(children:[const Text('Заказы клиентов'),for(final j in [{'name':'Подготовка','duration':180,'pay':2000},{'name':'Перегон','duration':480,'pay':4500},{'name':'Автоподбор','duration':720,'pay':6500}]) action('${j['name']} · ${rub(j['pay'] as int)}',lastJob==day||tasks.any((t)=>t['kind']=='job')?null:()=>act((){lastJob=day;tasks.add({'kind':'job','end':minutes+(j['duration'] as int),'reward':j['pay']});}))])),...tasks.map((t)=>panel(Text('${t['kind']} · осталось ${max(0,(t['end'] as int)-minutes)} мин'))),panel(action(won?'Ferrari приобретена':'Купить Ferrari · 45 млн ₽',won||cash<45000000?null:()=>act((){entry(day<=365?'Ferrari: цель года выполнена':'Ferrari приобретена',-45000000);won=true;})))]:ledger.map((e)=>panel(Row(children:[Expanded(child:Text(e['name'])),Text(rub(e['amount']),style:TextStyle(color:e['amount']>=0?Colors.greenAccent:Colors.redAccent))]))).toList()))]),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const [NavigationDestination(icon:Icon(Icons.storefront),label:'Рынок'),NavigationDestination(icon:Icon(Icons.garage),label:'Гараж'),NavigationDestination(icon:Icon(Icons.business_center),label:'Бизнес'),NavigationDestination(icon:Icon(Icons.receipt_long),label:'Финансы')])));}
}
