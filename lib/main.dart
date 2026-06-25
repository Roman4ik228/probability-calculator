import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;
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

// --- ОБ'ЄДНАНИЙ МОДУЛЬ MTG ---
class MtgCard {
  String id;
  String name;
  String type;
  int manaValue;
  String price;
  String imageUrl;
  List<String> colors;
  int count;

  MtgCard({
    this.id = '',
    required this.name,
    required this.type,
    this.manaValue = 0,
    this.price = '0',
    this.imageUrl = '',
    required this.colors,
    this.count = 1,
  });
}

class MtgDeckBuilder extends StatefulWidget {
  const MtgDeckBuilder({super.key});
  @override 
  State<MtgDeckBuilder> createState() => _MtgDeckBuilderState();
}

class _MtgDeckBuilderState extends State<MtgDeckBuilder> {
  List<MtgCard> deck = [];

  void _addCard(MtgCard card) {
    setState(() {
      int index = deck.indexWhere((element) => element.id == card.id && card.id.isNotEmpty);
      if (index != -1) {
        deck[index].count++;
      } else {
        deck.add(card);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("${card.name} додано до колоди!")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3, 
      child: Scaffold(
        appBar: AppBar(
          title: const Text('MTG: Конструктор та Аналітика'), 
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.search), text: 'Пошук'),
              Tab(icon: Icon(Icons.collections_bookmark), text: 'Колода'),
              Tab(icon: Icon(Icons.bar_chart), text: 'Аналіз')
            ]
          )
        ),
        body: TabBarView(children: [
          CardSearchScreen(onAdd: _addCard),
          MyDeckScreen(deck: deck),
          MtgAnalyticsScreen(deck: deck),
        ]),
      )
    );
  }
}

// Екран пошуку по API
class CardSearchScreen extends StatefulWidget {
  final Function(MtgCard) onAdd;
  const CardSearchScreen({super.key, required this.onAdd});

  @override
  State<CardSearchScreen> createState() => _CardSearchScreenState();
}

class _CardSearchScreenState extends State<CardSearchScreen> {
  Map<String, dynamic>? _cardData;
  bool _isLoading = false;
  String? _error;

  final Map<String, String> _headers = {
    'User-Agent': 'DiceStatsProApp/2.0',
    'Accept': 'application/json',
  };

  Future<void> _searchCard(String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;

    setState(() { _isLoading = true; _error = null; _cardData = null; });

    final url = Uri.https('api.scryfall.com', '/cards/named', {'fuzzy': cleanName});
    
    try {
      final response = await http.get(url, headers: _headers);
      final data = json.decode(response.body);

      if (response.statusCode == 200) {
        setState(() { _cardData = data; _isLoading = false; });
      } else {
        setState(() { _error = data['details'] ?? "Помилка сервера."; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _error = "Помилка мережі. Перевірте інтернет."; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: "Введіть назву карти (Scryfall API)",
              suffixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onSubmitted: _searchCard,
          ),
          const SizedBox(height: 20),
          if (_isLoading) const CircularProgressIndicator(),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
          if (_cardData != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.network(_cardData!['image_uris']?['normal'] ?? '', height: 300, errorBuilder: (c, e, s) => const Icon(Icons.broken_image, size: 100)),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                // Мапінг кольорів та типу для аналітики
                List<dynamic> rawColors = _cardData!['colors'] ?? [];
                List<String> colors = rawColors.map((c) {
                  if (c == 'W') return 'White'; if (c == 'U') return 'Blue';
                  if (c == 'B') return 'Black'; if (c == 'R') return 'Red';
                  if (c == 'G') return 'Green'; return 'Colorless';
                }).cast<String>().toList();
                if (colors.isEmpty) colors.add('Colorless');

                String typeLine = _cardData!['type_line'] ?? '';
                String mainType = 'Other';
                if (typeLine.contains('Land')) mainType = 'Land';
                else if (typeLine.contains('Creature')) mainType = 'Creature';
                else if (typeLine.contains('Instant')) mainType = 'Instant';
                else if (typeLine.contains('Sorcery')) mainType = 'Sorcery';
                else if (typeLine.contains('Artifact')) mainType = 'Artifact';
                else if (typeLine.contains('Planeswalker')) mainType = 'Planeswalker';

                widget.onAdd(MtgCard(
                  id: _cardData!['id'],
                  name: _cardData!['name'],
                  type: mainType,
                  manaValue: (_cardData!['cmc'] ?? 0).toInt(),
                  price: _cardData!['prices']?['usd'] ?? '0',
                  imageUrl: _cardData!['image_uris']?['small'] ?? '',
                  colors: colors,
                ));
              },
              icon: const Icon(Icons.add),
              label: const Text("Додати в колоду"),
            ),
          ],
        ],
      ),
    );
  }
}

// Екран перегляду колоди
class MyDeckScreen extends StatelessWidget {
  final List<MtgCard> deck;
  const MyDeckScreen({super.key, required this.deck});

  @override
  Widget build(BuildContext context) {
    if (deck.isEmpty) return const Center(child: Text("Колода порожня. Додай карти через пошук."));

    return ListView.builder(
      itemCount: deck.length,
      itemBuilder: (context, i) => ListTile(
        leading: deck[i].imageUrl.isNotEmpty 
            ? Image.network(deck[i].imageUrl, width: 50, errorBuilder: (c, e, s) => const Icon(Icons.image)) 
            : const CircleAvatar(child: Icon(Icons.style)),
        title: Text(deck[i].name),
        subtitle: Text("${deck[i].type} | CMC: ${deck[i].manaValue} | \$${deck[i].price}"),
        trailing: CircleAvatar(child: Text("x${deck[i].count}")),
      ),
    );
  }
}

// Екран аналітики
class MtgAnalyticsScreen extends StatefulWidget {
  final List<MtgCard> deck;
  const MtgAnalyticsScreen({super.key, required this.deck});

  @override
  State<MtgAnalyticsScreen> createState() => _MtgAnalyticsScreenState();
}

class _MtgAnalyticsScreenState extends State<MtgAnalyticsScreen> {
  String searchName = "";
  int cardsDrawn = 7;

  @override
  Widget build(BuildContext context) {
    int total = widget.deck.fold(0, (s, c) => s + c.count);
    MtgCard? found; 
    try { found = widget.deck.firstWhere((c) => c.name.toLowerCase().contains(searchName.toLowerCase()) && searchName.isNotEmpty); } catch(_){}
    double p = 0; 
    if(found != null && total > 0) { 
      double pf = 1.0; 
      for(int i=0; i<cardsDrawn; i++) pf *= (total - found.count - i) / (total - i); 
      p = (1-pf)*100; 
    }
    
    return SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
      TextField(decoration: const InputDecoration(labelText: 'Симуляція: Пошук карти в руці', prefixIcon: Icon(Icons.search)), onChanged: (v)=>setState(()=>searchName=v)),
      Text('Взято карт: $cardsDrawn | Всього в колоді: $total'),
      Slider(value: cardsDrawn.toDouble(), min:1, max:30, onChanged: (v)=>setState(()=>cardsDrawn=v.toInt())),
      Text('${p.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 42, color: Colors.orange, fontWeight: FontWeight.bold)),
      const SizedBox(height: 20),
      const Text('Мана-крива (Червоний: Вартість, Зелений: Землі)'),
      const SizedBox(height: 20),
      SizedBox(height: 180, child: LineChart(LineChartData(lineBarsData: [
        LineChartBarData(spots: List.generate(11, (t) {
          int lands = widget.deck.where((c)=>c.type=='Land').fold(0, (s,c)=>s+c.count);
          return FlSpot(t.toDouble(), total==0?0:((lands/total)*(7+t)).clamp(0, t).toDouble());
        }), color: Colors.green, isCurved: true),
        LineChartBarData(spots: List.generate(11, (t) {
          int cost = widget.deck.where((c)=>c.manaValue==t && c.type!='Land').fold(0, (s,c)=>s+c.count);
          return FlSpot(t.toDouble(), cost.toDouble());
        }), color: Colors.red, isCurved: true),
      ]))),
    ]));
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

// --- МОДУЛЬ DnD (З АНІМАЦІЄЮ) ---
class DnDCalculator extends StatefulWidget {
  const DnDCalculator({super.key});
  @override 
  State<DnDCalculator> createState() => _DnDCalculatorState();
}

// Додаємо SingleTickerProviderStateMixin для роботи з анімацією
class _DnDCalculatorState extends State<DnDCalculator> with SingleTickerProviderStateMixin {
  int d = 20, n = 1, t = 10; 
  bool isSum = true; 
  double res = -1;
  
  // Змінні для анімації
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isRolling = false;

  @override
  void initState() {
    super.initState();
    // Налаштовуємо контролер на 1.5 секунди (за вимогами ТЗ)
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    // Використовуємо криву з "відскоком" у кінці (easeOutBack)
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Функція запуску кидка
  void _rollDice() {
    setState(() {
      _isRolling = true;
      res = -1; // Ховаємо попередній результат
    });
    
    _controller.forward(from: 0.0).then((_) {
      // Коли анімація завершилась, рахуємо і показуємо результат
      setState(() {
        res = isSum ? _calcSum(n, d, t) : (1 - pow((t - 1) / d, n)) * 100;
        _isRolling = false;
      });
    });
  }

  double _calcSum(int count, int sides, int target) {
    if (target <= count) return 100.0; 
    if (target > count * sides) return 0.0;
    List<double> dp = List.filled(count * sides + 1, 0); dp[0] = 1.0;
    for (int i = 1; i <= count; i++) {
      List<double> nxt = List.filled(count * sides + 1, 0);
      for (int s = 1; s <= count * sides; s++) { 
        for (int k = 1; k <= sides; k++) { 
          if (s - k >= 0) nxt[s] += dp[s - k]; 
        } 
      }
      dp = nxt;
    }
    double total = pow(sides.toDouble(), count.toDouble()).toDouble();
    double win = 0; 
    for (int s = target; s <= count * sides; s++) win += dp[s];
    return (win / total) * 100.0;
  }

  // Генеруємо унікальний колір в залежності від типу кубика
  Color _getDiceColor(int sides) {
    switch (sides) {
      case 4: return Colors.orange;
      case 6: return Colors.blue;
      case 8: return Colors.green;
      case 10: return Colors.purple;
      case 12: return Colors.teal;
      case 20: return Colors.red;
      default: return Colors.indigo;
    }
  }

  @override 
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DnD: Кидок та Ймовірність')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20), 
        child: Column(children: [
          SegmentedButton(
            segments: const [
              ButtonSegment(value: true, label: Text('Сума')), 
              ButtonSegment(value: false, label: Text('Один куб'))
            ], 
            selected: {isSum}, 
            onSelectionChanged: (v) => setState(() => isSum = v.first)
          ),
          const SizedBox(height: 20),
          
          Text('Тип куба: d$d', style: const TextStyle(fontWeight: FontWeight.bold)),
          Slider(value: d.toDouble(), min: 4, max: 20, divisions: 4, onChanged: (v) => setState(() => d = v.toInt())),
          
          Text('Кількість кубів: $n'), 
          Slider(value: n.toDouble(), min: 1, max: 20, divisions: 19, onChanged: (v) => setState(() => n = v.toInt())),
          
          Text('Цільовий результат: $t+'),
          Slider(value: t.toDouble().clamp(1, (isSum ? d * n : d).toDouble()), min: 1, max: (isSum ? d * n : d).toDouble(), onChanged: (v) => setState(() => t = v.toInt())),
          
          const SizedBox(height: 20),
          
          // Зона анімації та результату
          SizedBox(
            height: 150,
            child: Center(
              child: _isRolling
                  ? AnimatedPolyhedron(  // <--- ЗМІНА ТУТ
                      animation: _animation,
                      diceType: d,
                      color: _getDiceColor(d),
                    )
                  : res >= 0
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Шанс успіху:', style: TextStyle(color: Colors.grey.shade600, fontSize: 18)),
                            Text('${res.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.indigo)),
                          ],
                        )
                      : const Text('Натисніть кнопку, щоб кинути дайси', style: TextStyle(color: Colors.grey)),
            ),
          ),          
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.casino),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
            ),
            onPressed: _isRolling ? null : _rollDice, 
            label: const Text('КИНУТИ ДАЙСИ', style: TextStyle(fontSize: 18)),
          ),
        ]),
      ),
    );
  }
}

// --- 2.5D БАГАТОГРАННИК ДЛЯ АЛЬФА-ВЕРСІЇ ---
class AnimatedPolyhedron extends StatelessWidget {
  final Animation<double> animation;
  final int diceType;
  final Color color;

  const AnimatedPolyhedron({
    super.key,
    required this.animation,
    required this.diceType,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    const double size = 90.0;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        // Обертання по осях X та Y для псевдо-3D ефекту
        final angleX = animation.value * 6 * pi; 
        final angleY = animation.value * 4 * pi;

        return Transform(
          alignment: FractionalOffset.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002) // Перспектива
            ..rotateX(angleX)
            ..rotateY(angleY),
          child: ClipPath(
            clipper: DiceClipper(diceType),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color,
                // Додаємо градієнт для імітації об'ємного освітлення
                gradient: RadialGradient(
                  colors: [color.withOpacity(0.6), color],
                  center: Alignment.topLeft,
                  radius: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                'd$diceType',
                style: const TextStyle(
                  color: Colors.white, 
                  fontSize: 24, 
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 4, offset: Offset(1, 1))]
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Інструмент, який вирізає правильну форму для кубика
class DiceClipper extends CustomClipper<Path> {
  final int diceType;
  DiceClipper(this.diceType);

  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;

    switch (diceType) {
      case 4: // Тетраедр (Трикутник)
        path.moveTo(w / 2, 0);
        path.lineTo(w, h);
        path.lineTo(0, h);
        break;
      case 8: // Октаедр (Ромб)
        path.moveTo(w / 2, 0);
        path.lineTo(w, h / 2);
        path.lineTo(w / 2, h);
        path.lineTo(0, h / 2);
        break;
      case 10: // Декаедр (Кайт / Дельтоїд)
        path.moveTo(w / 2, 0);
        path.lineTo(w, h * 0.4);
        path.lineTo(w / 2, h);
        path.lineTo(0, h * 0.4);
        break;
      case 12: // Додекаедр (П'ятикутник)
        path.moveTo(w / 2, 0);
        path.lineTo(w, h * 0.4);
        path.lineTo(w * 0.8, h);
        path.lineTo(w * 0.2, h);
        path.lineTo(0, h * 0.4);
        break;
      case 20: // Ікосаедр (Шестикутник)
        path.moveTo(w / 2, 0);
        path.lineTo(w, h * 0.25);
        path.lineTo(w, h * 0.75);
        path.lineTo(w / 2, h);
        path.lineTo(0, h * 0.75);
        path.lineTo(0, h * 0.25);
        break;
      default: // d6 (Квадрат із закругленнями)
        path.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), const Radius.circular(15)));
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => true;
}