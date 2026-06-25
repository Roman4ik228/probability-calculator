import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';

void main() => runApp(const DiplomatApp());

class DiplomatApp extends StatelessWidget {
  const DiplomatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Dice & Stats Pro',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        textTheme: GoogleFonts.philosopherTextTheme(),
      ),
      home: const MainMenu(),
    );
  }
}

// --- ГОЛОВНЕ МЕНЮ ---
class MainMenu extends StatelessWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dice & Stats Pro'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _gameCard(context, 'DnD: Розширений розрахунок', Icons.casino, const DnDCalculator()),
          _gameCard(context, 'Покер: Шанс на комбінацію', Icons.style, const PokerCalculator()),
          _gameCard(context, 'MTG: Конструктор та Аналітика', Icons.auto_awesome, const MtgDeckBuilder()),
          _gameCard(context, 'Мертвий сезон: Виживання', Icons.coronavirus, const DeadOfWinterCalculator()),
        ],
      ),
    );
  }

  Widget _gameCard(BuildContext context, String title, IconData icon, Widget target) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 40, color: Colors.indigo),
        title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        subtitle: const Text('Натисніть, щоб відкрити'),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => target)),
      ),
    );
  }
}

// --- МОДУЛЬ МЕРТВИЙ СЕЗОН ---
class DeadOfWinterCalculator extends StatefulWidget {
  const DeadOfWinterCalculator({super.key});
  @override State<DeadOfWinterCalculator> createState() => _DeadOfWinterCalculatorState();
}

class _DeadOfWinterCalculatorState extends State<DeadOfWinterCalculator> {
  int moveCount = 1;
  int deckSize = 20;
  int targetItems = 5;
  int drawCount = 2;

  double _calculateHypergeometric(int N, int K, int n) {
    if (n > N || K > N || n <= 0) return 0;
    double pFail = 1.0;
    for (int i = 0; i < n; i++) { pFail *= (N - K - i) / (N - i); }
    return (1 - pFail).clamp(0.0, 1.0) * 100;
  }

  @override
  Widget build(BuildContext context) {
    double biteProb = (1 - pow(11 / 12, moveCount)) * 100;
    double anyProb = (1 - pow(6 / 12, moveCount)) * 100;
    double searchProb = _calculateHypergeometric(deckSize, targetItems, drawCount);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Мертвий сезон'),
          bottom: const TabBar(tabs: [Tab(text: 'Ризик'), Tab(text: 'Пошук')]),
        ),
        body: TabBarView(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Text('Кількість ризикованих дій: $moveCount', style: const TextStyle(fontSize: 18)),
                Slider(value: moveCount.toDouble(), min: 1, max: 10, divisions: 9, onChanged: (v) => setState(() => moveCount = v.toInt())),
                const SizedBox(height: 20),
                _resBox('Шанс УКУСУ (Смерть):', biteProb, Colors.red),
                _resBox('Будь-яка рана:', anyProb, Colors.orange),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                _sld('Карт у локації', deckSize, 5, 30, (v) => setState(() => deckSize = v.toInt())),
                _sld('Потрібних карт', targetItems, 1, deckSize, (v) => setState(() => targetItems = v.toInt())),
                _sld('Сила пошуку', drawCount, 1, 10, (v) => setState(() => drawCount = v.toInt())),
                const Divider(),
                Text('Шанс успіху: ${searchProb.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue)),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resBox(String t, double v, Color c) => Container(
    margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(15), width: double.infinity,
    decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: c)),
    child: Column(children: [Text(t), Text('${v.toStringAsFixed(1)}%', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: c))]),
  );
  Widget _sld(String l, int v, int min, int max, Function(double) onChanged) => 
    Column(children: [Text('$l: $v'), Slider(value: v.toDouble().clamp(min.toDouble(), max.toDouble()), min: min.toDouble(), max: max.toDouble(), onChanged: onChanged)]);
}

// --- МОДУЛЬ MTG ---
class MtgCard {
  String name; String type; List<String> colors; int count; int manaValue;
  MtgCard({required this.name, required this.type, required this.colors, this.count = 1, this.manaValue = 0});
}

class MtgDeckBuilder extends StatefulWidget {
  const MtgDeckBuilder({super.key});
  @override State<MtgDeckBuilder> createState() => _MtgDeckBuilderState();
}

class _MtgDeckBuilderState extends State<MtgDeckBuilder> {
  List<MtgCard> deck = [];
  String searchName = "";
  int cardsDrawn = 7;
  final Map<String, Color> colorMap = {'White': const Color(0xFFF9FAF4), 'Blue': const Color(0xFF0E68AB), 'Black': const Color(0xFF150B00), 'Red': const Color(0xFFD3202A), 'Green': const Color(0xFF00733E), 'Colorless': const Color(0xFFB3B3B3)};

  void _showCardDialog({int? index}) {
    final bool isEdit = index != null;
    final card = isEdit ? deck[index] : null;
    String name = card?.name ?? "";
    String type = card?.type ?? 'Creature';
    List<String> colors = card != null ? List.from(card.colors) : [];
    int count = card?.count ?? 4;
    int mana = card?.manaValue ?? 0;

    showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
      title: Text(isEdit ? 'Редагувати' : 'Додати'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: TextEditingController(text: name)..selection = TextSelection.collapsed(offset: name.length), decoration: const InputDecoration(labelText: 'Назва'), onChanged: (v) => name = v),
        DropdownButtonFormField(value: type, items: ['Land','Creature','Instant','Sorcery','Artifact','Planeswalker'].map((t)=>DropdownMenuItem(value:t, child:Text(t))).toList(), onChanged: (v)=>setS(()=>type=v as String)),
        const SizedBox(height: 10),
        if(type != 'Land') ...[
          Text('Мана: $mana'), 
          Slider(value: mana.toDouble(), min:0, max:15, divisions: 15, onChanged: (v)=>setS(()=>mana=v.toInt())),
        ],
        const Text('Кольори:'),
        Wrap(spacing: 8, children: colorMap.keys.map((c)=>GestureDetector(onTap: ()=>setS(()=>colors.contains(c)?colors.remove(c):colors.add(c)), child: CircleAvatar(backgroundColor: colorMap[c], radius: 15, child: colors.contains(c)?const Icon(Icons.check, size:15, color: Colors.white):null))).toList()),
        const SizedBox(height: 10),
        Text('Кількість: $count'), 
        Slider(value: count.toDouble(), min:1, max:4, divisions: 3, onChanged: (v)=>setS(()=>count=v.toInt())),
      ])),
      actions: [
        if(isEdit) TextButton(onPressed: (){setState(()=>deck.removeAt(index));Navigator.pop(ctx);}, child: const Text('Видалити', style: TextStyle(color: Colors.red))),
        ElevatedButton(onPressed: (){setState(()=>isEdit?deck[index]=MtgCard(name:name,type:type,colors:colors,count:count,manaValue:mana):deck.add(MtgCard(name:name,type:type,colors:colors,count:count,manaValue:mana)));Navigator.pop(ctx);}, child: const Text('Зберегти')),
      ],
    )));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(length: 2, child: Scaffold(
      appBar: AppBar(title: const Text('MTG Аналітика'), bottom: const TabBar(tabs: [Tab(text: 'Колода'), Tab(text: 'Аналіз')])),
      body: TabBarView(children: [
        ListView.builder(itemCount: deck.length, itemBuilder: (ctx, i) => ListTile(onTap: ()=>_showCardDialog(index:i), leading: CircleAvatar(backgroundColor: deck[i].colors.isNotEmpty?colorMap[deck[i].colors.first]:Colors.grey), title: Text(deck[i].name), subtitle: Text('${deck[i].type} | CMC: ${deck[i].manaValue}'), trailing: Text('x${deck[i].count}'))),
        _buildAnalytics(),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: ()=>_showCardDialog(), child: const Icon(Icons.add)),
    ));
  }

  Widget _buildAnalytics() {
    int total = deck.fold(0, (s, c) => s + c.count);
    MtgCard? found; try { found = deck.firstWhere((c) => c.name.toLowerCase().contains(searchName.toLowerCase()) && searchName.isNotEmpty); } catch(_){}
    double p = 0; if(found != null && total > 0) { double pf = 1.0; for(int i=0; i<cardsDrawn; i++) pf *= (total - found.count - i) / (total - i); p = (1-pf)*100; }
    
    return SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
      TextField(decoration: const InputDecoration(labelText: 'Пошук карти', prefixIcon: Icon(Icons.search)), onChanged: (v)=>setState(()=>searchName=v)),
      Text('Взято карт: $cardsDrawn'),
      Slider(value: cardsDrawn.toDouble(), min:1, max:30, onChanged: (v)=>setState(()=>cardsDrawn=v.toInt())),
      Text('${p.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 42, color: Colors.orange, fontWeight: FontWeight.bold)),
      const SizedBox(height: 20),
      const Text('Мана-крива та притік'),
      SizedBox(height: 180, child: LineChart(LineChartData(lineBarsData: [
        LineChartBarData(spots: List.generate(11, (t) {
          int lands = deck.where((c)=>c.type=='Land').fold(0, (s,c)=>s+c.count);
          return FlSpot(t.toDouble(), total==0?0:((lands/total)*(7+t)).clamp(0, t).toDouble());
        }), color: Colors.green),
        LineChartBarData(spots: List.generate(11, (t) {
          int cost = deck.where((c)=>c.manaValue==t && c.type!='Land').fold(0, (s,c)=>s+c.count);
          return FlSpot(t.toDouble(), cost.toDouble());
        }), color: Colors.red),
      ]))),
    ]));
  }
}

// --- МОДУЛЬ ПОКЕР ---
class PokerCalculator extends StatefulWidget {
  const PokerCalculator({super.key});
  @override State<PokerCalculator> createState() => _PokerCalculatorState();
}
class _PokerCalculatorState extends State<PokerCalculator> {
  final List<String> ranks = ['2','3','4','5','6','7','8','9','10','J','Q','K','A'];
  final Map<String, String> suits = {'Піка':'♠️','Чирва':'♥️','Бубна':'♦️','Трефа':'♣️'};
  String r1='A', s1='Піка', r2='K', s2='Піка', combo='Пара'; double res=-1;

  final List<String> combinations = ['Пара', 'Дві пари', 'Сет (Трійка)', 'Стріт', 'Флеш', 'Фул-Хаус', 'Каре', 'Стріт-Флеш', 'Роял-Флеш'];

  void calculate() {
    setState(() {
      if (r1 == r2 && s1 == s2) { res = -2; return; }
      bool isSuited = s1 == s2; bool isPaired = r1 == r2;
      switch (combo) {
        case 'Пара': res = isPaired ? 100.0 : 32.4; break;
        case 'Дві пари': res = isPaired ? 16.7 : 12.0; break;
        case 'Сет (Трійка)': res = isPaired ? 11.8 : 1.35; break;
        case 'Стріт': res = 4.62; break;
        case 'Флеш': res = isSuited ? 6.4 : 1.9; break;
        case 'Фул-Хаус': res = isPaired ? 0.98 : 0.1; break;
        case 'Каре': res = isPaired ? 0.25 : 0.01; break;
        case 'Стріт-Флеш': res = isSuited ? 0.01 : 0.001; break;
        case 'Роял-Флеш': res = isSuited ? 0.0008 : 0.0; break;
        default: res = 0.0;
      }
    });
  }

  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Покер')),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [
          _pkr(r1, s1, (v)=>setState(()=>r1=v), (v)=>setState(()=>s1=v)),
          _pkr(r2, s2, (v)=>setState(()=>r2=v), (v)=>setState(()=>s2=v)),
        ]),
        const SizedBox(height: 10),
        DropdownButtonFormField(value: combo, items: combinations.map((e)=>DropdownMenuItem(value:e, child:Text(e))).toList(), onChanged: (v)=>setState(()=>combo=v!)),
        ElevatedButton(onPressed: calculate, child: const Text('Розрахувати')),
        if(res == -2) const Text('Помилка: карти однакові!', style: TextStyle(color: Colors.red)),
        if(res >= 0) Text('${res.toStringAsFixed(res < 0.1 ? 4 : 2)}%', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
      ])),
    );
  }
  Widget _pkr(String r, String s, Function(String) or, Function(String) os) => Expanded(child: Column(children: [
    DropdownButton(value: r, isExpanded: true, items: ranks.map((e)=>DropdownMenuItem(value:e, child:Text(e))).toList(), onChanged: (v)=>or(v!)),
    DropdownButton(value: s, isExpanded: true, items: suits.entries.map((e)=>DropdownMenuItem(value:e.key, child:Text('${e.value} ${e.key}'))).toList(), onChanged: (v)=>os(v!)),
  ]));
}

// --- МОДУЛЬ DnD ---
class DnDCalculator extends StatefulWidget {
  const DnDCalculator({super.key});
  @override State<DnDCalculator> createState() => _DnDCalculatorState();
}
class _DnDCalculatorState extends State<DnDCalculator> {
  int d=20, n=1, t=10; bool isSum=true; double res=-1;
  double _calcSum(int count, int sides, int target) {
    if (target <= count) return 100.0; if (target > count * sides) return 0.0;
    List<double> dp = List.filled(count * sides + 1, 0); dp[0] = 1.0;
    for (int i = 1; i <= count; i++) {
      List<double> nxt = List.filled(count * sides + 1, 0);
      for (int s = 1; s <= count * sides; s++) { for (int k = 1; k <= sides; k++) { if (s - k >= 0) nxt[s] += dp[s - k]; } }
      dp = nxt;
    }
    double total = pow(sides.toDouble(), count.toDouble()).toDouble();
    double win = 0; for (int s = target; s <= count * sides; s++) win += dp[s];
    return (win / total) * 100.0;
  }
  @override Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DnD')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
        SegmentedButton(segments: const [ButtonSegment(value:true, label:Text('Сума')), ButtonSegment(value:false, label:Text('Один куб'))], selected: {isSum}, onSelectionChanged: (v)=>setState(()=>isSum=v.first)),
        const SizedBox(height: 20),
        Text('Тип куба: d$d'),
        Slider(value: d.toDouble(), min:4, max:20, divisions: 4, onChanged: (v)=>setState(()=>d=v.toInt())),
        Text('Кількість кубів: $n'), 
        Slider(value: n.toDouble(), min:1, max:20, divisions: 19, onChanged: (v)=>setState(()=>n=v.toInt())),
        Text('Цільовий результат: $t+'),
        Slider(value: t.toDouble().clamp(1, (isSum?d*n:d).toDouble()), min:1, max: (isSum?d*n:d).toDouble(), onChanged: (v)=>setState(()=>t=v.toInt())),
        ElevatedButton(onPressed: ()=>setState(()=>res = isSum ? _calcSum(n, d, t) : (1 - pow((t-1)/d, n))*100), child: const Text('Розрахувати')),
        if(res >= 0) Text('${res.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.indigo)),
      ])),
    );
  }
}