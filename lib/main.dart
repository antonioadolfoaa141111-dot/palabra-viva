import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const PalabraVivaApp());
}

// Paleta exacta basada en el diseño aprobado
const Color kBg = Color(0xFF0E1116);
const Color kSurface = Color(0xFF171B22);
const Color kUserBubble = Color(0xFF232933);
const Color kBorder = Color(0xFF282F3A);
const Color kGold = Color(0xFFD8B467);
const Color kGoldBg = Color(0xFF221E15);
const Color kImpulseBg = Color(0xFF24191A);
const Color kImpulseAccent = Color(0xFFD47A6A);
const Color kSuccessAccent = Color(0xFF6BBF8E);
const Color kTextPrimary = Color(0xFFF3F4F6);
const Color kTextSecondary = Color(0xFF9CA3AF);

class PalabraVivaApp extends StatelessWidget {
  const PalabraVivaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Palabra Viva',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(
          primary: kGold,
          surface: kSurface,
          onPrimary: kBg,
          onSurface: kTextPrimary,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

// ==================== MODELOS ====================

class ChatMessage {
  final String id;
  final bool isUser;
  final String text;
  final String time;
  final String? verseRef;
  final String? verseTeaching;
  final bool isCrossroads;
  final String? impulsePath;
  final String? wisePath;
  final String? figureName;
  final String? figureStory;

  ChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.time,
    this.verseRef,
    this.verseTeaching,
    this.isCrossroads = false,
    this.impulsePath,
    this.wisePath,
    this.figureName,
    this.figureStory,
  });
}

class SavedTeaching {
  final String id;
  final String verseRef;
  final String teaching;
  final String savedDate;

  SavedTeaching({
    required this.id,
    required this.verseRef,
    required this.teaching,
    required this.savedDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'verseRef': verseRef,
        'teaching': teaching,
        'savedDate': savedDate,
      };

  factory SavedTeaching.fromJson(Map<String, dynamic> json) => SavedTeaching(
        id: json['id'] ?? '',
        verseRef: json['verseRef'] ?? '',
        teaching: json['teaching'] ?? '',
        savedDate: json['savedDate'] ?? '',
      );
}

class PrayerCapsule {
  final String id;
  final String situation;
  final String verseRef;
  final String teaching;
  final String? chosenStep;
  final DateTime createdAt;
  final DateTime unlockAt;
  final bool isOvercome;
  final String? outcomeNote;
  final DateTime? overcomeAt;

  PrayerCapsule({
    required this.id,
    required this.situation,
    required this.verseRef,
    required this.teaching,
    this.chosenStep,
    required this.createdAt,
    required this.unlockAt,
    this.isOvercome = false,
    this.outcomeNote,
    this.overcomeAt,
  });

  PrayerCapsule copyWith({
    bool? isOvercome,
    String? outcomeNote,
    DateTime? overcomeAt,
  }) {
    return PrayerCapsule(
      id: id,
      situation: situation,
      verseRef: verseRef,
      teaching: teaching,
      chosenStep: chosenStep,
      createdAt: createdAt,
      unlockAt: unlockAt,
      isOvercome: isOvercome ?? this.isOvercome,
      outcomeNote: outcomeNote ?? this.outcomeNote,
      overcomeAt: overcomeAt ?? this.overcomeAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'situation': situation,
        'verseRef': verseRef,
        'teaching': teaching,
        'chosenStep': chosenStep,
        'createdAt': createdAt.toIso8601String(),
        'unlockAt': unlockAt.toIso8601String(),
        'isOvercome': isOvercome,
        'outcomeNote': outcomeNote,
        'overcomeAt': overcomeAt?.toIso8601String(),
      };

  factory PrayerCapsule.fromJson(Map<String, dynamic> json) => PrayerCapsule(
        id: json['id'] ?? '',
        situation: json['situation'] ?? '',
        verseRef: json['verseRef'] ?? '',
        teaching: json['teaching'] ?? '',
        chosenStep: json['chosenStep'],
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
        unlockAt: DateTime.tryParse(json['unlockAt'] ?? '') ?? DateTime.now(),
        isOvercome: json['isOvercome'] ?? false,
        outcomeNote: json['outcomeNote'],
        overcomeAt: json['overcomeAt'] != null
            ? DateTime.tryParse(json['overcomeAt'])
            : null,
      );
}

class TopicGuide {
  final String category;
  final String title;
  final List<String> keywords;
  final String reply;
  final String verseRef;
  final String verseTeaching;
  final String impulsePath;
  final String wisePath;
  final String figureName;
  final String figureStory;

  const TopicGuide({
    required this.category,
    required this.title,
    required this.keywords,
    required this.reply,
    required this.verseRef,
    required this.verseTeaching,
    required this.impulsePath,
    required this.wisePath,
    required this.figureName,
    required this.figureStory,
  });
}

// ==================== MOTOR BÍBLICO OFFLINE + IA ====================

class BibleBrain {
  static const List<TopicGuide> guides = [
    TopicGuide(
      category: 'Paz mental',
      title: 'Ansiedad y preocupaciones',
      keywords: [
        'ansiedad',
        'ansioso',
        'preocupado',
        'preocupacion',
        'estres',
        'nervios',
        'miedo',
        'agobiado',
        'presion'
      ],
      reply:
          'No tienes que cargar todo el peso tú solo ni resolver el futuro hoy mismo. La Biblia invita a soltar la angustia a través de la oración y a enfocarte en dar un paso tranquilo a la vez:',
      verseRef: 'Filipenses 4:6-7',
      verseTeaching:
          'En lugar de dejarte consumir por la preocupación, lleva cada inquietud a Dios con sinceridad y gratitud; esa confianza trae una paz serena que cuida tu mente y tu corazón.',
      impulsePath:
          'Seguir dándole mil vueltas en tu cabeza toda la noche, imaginando el peor escenario y agotándote sin cambiar nada.',
      wisePath:
          'Anota hoy en una lista las dos cosas que sí están en tus manos hacer mañana, y suelta en oración lo que no puedes controlar.',
      figureName: 'Elías en el desierto',
      figureStory:
          'Aun después de grandes victorias, se sintió agotado y vencido por la presión; Dios primero lo dejó descansar y comer antes de mostrarle el siguiente paso.',
    ),
    TopicGuide(
      category: 'Relaciones',
      title: 'Rabia, peleas y ganas de responder feo',
      keywords: [
        'rabia',
        'enojo',
        'molesto',
        'pelea',
        'discutir',
        'responder',
        'insulto',
        'venganza',
        'furia',
        'fallo',
        'traicion'
      ],
      reply:
          'Cuando alguien te falla o te provoca, lo más fácil es explotar en caliente. Pero la sabiduría bíblica enseña que dominar tu reacción es señal de fuerza real, no de debilidad:',
      verseRef: 'Proverbios 15:1',
      verseTeaching:
          'Responder con calma y respeto apaga la tensión de una pelea, mientras que las palabras hirientes solo hacen el problema mucho más grande.',
      impulsePath:
          'Contestar en caliente con sarcasmo o insultos para desahogarte hoy, dañando la relación y sintiéndote peor después.',
      wisePath:
          'Espera al menos dos horas antes de contestar. Cuando baje la molestia, di con claridad qué te dolió sin atacar a la otra persona.',
      figureName: 'David frente a Saúl',
      figureStory:
          'Tuvo la oportunidad perfecta de vengarse de quien lo perseguía injustamente, pero eligió frenarse y mantener su conciencia limpia.',
    ),
    TopicGuide(
      category: 'Ánimo',
      title: 'Tristeza, desánimo o bajón',
      keywords: [
        'triste',
        'tristeza',
        'bajon',
        'llorar',
        'deprimido',
        'desanimo',
        'vacio',
        'cansado',
        'mal dia',
        'dolor'
      ],
      reply:
          'Estar mal un día no significa que hayas fallado ni que estés solo. La Biblia está llena de personas sinceras que expresaron su dolor sin esconderlo y encontraron consuelo:',
      verseRef: 'Salmos 34:18',
      verseTeaching:
          'Dios está especialmente cerca de quienes tienen el corazón herido y sostiene a los que sienten que ya no tienen fuerzas.',
      impulsePath:
          'Aislarte por completo, encerrarte con pensamientos negativos y convencerte de que nadie entiende lo que sientes.',
      wisePath:
          'Date permiso de descansar hoy, habla con alguien de confianza sobre cómo te sientes y haz una pequeña actividad que te despeje la mente.',
      figureName: 'David en los Salmos',
      figureStory:
          'No fingió estar siempre feliz: escribió abiertamente sus días más oscuros en forma de oración y poco a poco recuperó la esperanza.',
    ),
    TopicGuide(
      category: 'Decisiones',
      title: 'Dudas sobre qué camino tomar',
      keywords: [
        'decision',
        'decidir',
        'duda',
        'confundido',
        'camino',
        'futuro',
        'elegir',
        'consejo',
        'no se que hacer',
        'dilema'
      ],
      reply:
          'Cuando tienes una decisión importante enfrente, el apuro suele ser mal consejero. La Biblia anima a pedir claridad y rodearte de buenos consejos antes de lanzarte:',
      verseRef: 'Santiago 1:5',
      verseTeaching:
          'Si te falta claridad para saber cómo actuar, pídele sabiduría a Dios con confianza; Él la concede con generosidad y sin reproches.',
      impulsePath:
          'Elegir lo más rápido o lo que te presiona la gente alrededor sin pensar en cómo te afectará en unos meses.',
      wisePath:
          'Haz una pausa, evalúa cuál opción te deja en paz con tus valores y consulta la opinión de una persona madura que te aprecie.',
      figureName: 'Salomón al iniciar su reinado',
      figureStory:
          'Al recibir una gran responsabilidad siendo joven, en vez de pedir fama o riqueza, pidió un corazón sabio para distinguir lo correcto.',
    ),
    TopicGuide(
      category: 'Sanidad',
      title: 'Perdonar y soltar rencor',
      keywords: [
        'perdon',
        'perdonar',
        'rencor',
        'odio',
        'herida',
        'disculpa',
        'ofensa',
        'lastimo'
      ],
      reply:
          'Perdonar no es justificar lo que te hicieron ni fingir que no dolió; es decidir que esa herida no va a controlar tu paz de aquí en adelante:',
      verseRef: 'Colosenses 3:13',
      verseTeaching:
          'Aprende a tener paciencia con los errores ajenos y a perdonar de corazón, recordando la misma compasión con la que Dios nos trata.',
      impulsePath:
          'Guardar el rencor y revivir la ofensa cada día, cargando un veneno que termina haciéndote más daño a ti que al otro.',
      wisePath:
          'Decide soltar el deseo de venganza hoy. Puedes perdonar para liberar tu mente, manteniendo límites sanos si hace falta.',
      figureName: 'José y sus hermanos',
      figureStory:
          'Sus propios hermanos lo traicionaron y lo vendieron, pero años después eligió perdonarlos y cortar el ciclo de venganza en su familia.',
    ),
    TopicGuide(
      category: 'Propósito',
      title: 'Estudios, metas y miedo a fallar',
      keywords: [
        'estudio',
        'examen',
        'proyecto',
        'trabajo',
        'fallar',
        'fracaso',
        'meta',
        'esfuerzo',
        'pereza',
        'flojera',
        'exito'
      ],
      reply:
          'El miedo a equivocarse paraliza más que los errores mismos. La Biblia valora el esfuerzo constante, la disciplina diaria y el valor para empezar:',
      verseRef: 'Josué 1:9',
      verseTeaching:
          'Avanza con valentía y firmeza; no dejes que el temor ni el desánimo te detengan, porque Dios camina contigo en cada etapa.',
      impulsePath:
          'Dejar todo para última hora o rendirte antes de intentar solo por miedo a que no salga perfecto.',
      wisePath:
          'Divide lo que tienes pendiente en bloques pequeños de 25 minutos y empieza hoy por la parte más sencilla para agarrar ritmo.',
      figureName: 'Nehemías reconstruyendo el muro',
      figureStory:
          'Frente a una obra que parecía imposible y llena de críticas, organizó el trabajo por secciones y no paró hasta terminarla.',
    ),
    TopicGuide(
      category: 'Carácter',
      title: 'Tentación y presión de grupo',
      keywords: [
        'tentacion',
        'pecado',
        'presion',
        'amigos',
        'malo',
        'dudoso',
        'caer',
        'vicio',
        'habito',
        'mentir',
        'mentira'
      ],
      reply:
          'Cuando todos empujan hacia algo que sabes que te va a traer problemas, mantenerse firme cuesta, pero siempre hay una salida limpia antes de cruzar la línea:',
      verseRef: '1 Corintios 10:13',
      verseTeaching:
          'Ninguna prueba que enfrentes es imposible de superar; en medio de cada tentación siempre existe una salida para mantenerte firme.',
      impulsePath:
          'Ceder solo para encajar o por un gusto de cinco minutos, sabiendo que después vendrán la culpa y las consecuencias.',
      wisePath:
          'Aléjate a tiempo del ambiente o la situación que te empuja a caer y sé directo diciendo que no, sin sentir que debes explicaciones largas.',
      figureName: 'Daniel en Babilonia',
      figureStory:
          'Aunque estaba lejos de casa y bajo mucha presión para cambiar sus principios, decidió mantenerse fiel en lo pequeño desde el primer día.',
    ),
    TopicGuide(
      category: 'Afecto',
      title: 'Amor, pareja y amistad sana',
      keywords: [
        'amor',
        'novia',
        'novio',
        'pareja',
        'amistad',
        'amigo',
        'querer',
        'celos',
        'confianza',
        'relacion'
      ],
      reply:
          'El amor verdadero en la Biblia no es solo una emoción intensa de un rato; se nota en el trato diario, la paciencia, la lealtad y el respeto mutuo:',
      verseRef: '1 Corintios 13:4-5',
      verseTeaching:
          'El amor auténtico es paciente y bondadoso; no se deja llevar por los celos, el orgullo ni el egoísmo, y busca siempre el bien del otro.',
      impulsePath:
          'Actuar por celos, orgullo o querer tener siempre la razón, dejando que pequeños roces enfríen el cariño.',
      wisePath:
          'Escucha de verdad lo que la otra persona necesita hoy y demuéstrale tu aprecio con un gesto sincero, sin esperar que adivine lo que sientes.',
      figureName: 'Rut y Noemí',
      figureStory:
          'En el momento más duro, Rut demostró que el cariño de verdad se mide por la lealtad cuando las cosas no son fáciles.',
    ),
    TopicGuide(
      category: 'Gratitud',
      title: 'Soledad y gratitud diaria',
      keywords: [
        'solo',
        'soledad',
        'nadie',
        'gracias',
        'gratitud',
        'versiculo del dia',
        'dia',
        'paz',
        'bendicion'
      ],
      reply:
          'Incluso en días silenciosos donde parece que nadie nota tu esfuerzo, no caminas a la deriva. Agradecer lo pequeño también cambia cómo ves el panorama:',
      verseRef: 'Salmos 23:1-3',
      verseTeaching:
          'Cuando confías tu camino a Dios como tu guía, no te falta lo esencial: Él renueva tus fuerzas y te conduce por sendas seguras.',
      impulsePath:
          'Comparar tu vida con lo que ves en redes sociales y enfocarte únicamente en lo que te falta.',
      wisePath:
          'Dedica dos minutos hoy a reconocer tres cosas buenas que ya tienes y escribe un mensaje sincero a alguien que aprecies.',
      figureName: 'Ester en momentos de incertidumbre',
      figureStory:
          'Pensó que su posición no bastaba para cambiar nada, pero descubrió que estaba exactamente en el lugar adecuado para hacer el bien.',
    ),
  ];

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n');
  }

  static TopicGuide matchOffline(String query) {
    final norm = _normalize(query);
    TopicGuide? best;
    int bestScore = 0;

    for (final g in guides) {
      int score = 0;
      for (final kw in g.keywords) {
        if (norm.contains(kw)) score += 2;
      }
      if (norm.contains(_normalize(g.category))) score += 1;
      if (score > bestScore) {
        bestScore = score;
        best = g;
      }
    }

    if (best != null) return best;

    // Si es una pregunta abierta sin palabra clave directa, rotar de forma útil
    final idx = query.length % guides.length;
    final fallback = guides[idx];
    return TopicGuide(
      category: fallback.category,
      title: fallback.title,
      keywords: fallback.keywords,
      reply:
          'Buena pregunta. Mirando tu situación desde los principios de la Biblia, vale la pena frenar un momento y enfocarte en lo que te da paz y claridad real:',
      verseRef: fallback.verseRef,
      verseTeaching: fallback.verseTeaching,
      impulsePath: fallback.impulsePath,
      wisePath: fallback.wisePath,
      figureName: fallback.figureName,
      figureStory: fallback.figureStory,
    );
  }

  static Future<ChatMessage> generateReply({
    required String userText,
    required bool crossroadsMode,
    required String apiKey,
    required String time,
  }) async {
    if (apiKey.trim().isNotEmpty) {
      try {
        final aiMsg = await _askGemini(
          userText: userText,
          crossroadsMode: crossroadsMode,
          apiKey: apiKey.trim(),
          time: time,
        );
        if (aiMsg != null) return aiMsg;
      } catch (_) {
        // Si falla internet o la clave, cae suavemente al motor offline
      }
    }

    final guide = matchOffline(userText);
    return ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      isUser: false,
      text: crossroadsMode
          ? 'Aquí tienes los dos caminos frente a frente para que decidas con la cabeza fría:'
          : guide.reply,
      time: time,
      verseRef: guide.verseRef,
      verseTeaching: guide.verseTeaching,
      isCrossroads: crossroadsMode,
      impulsePath: guide.impulsePath,
      wisePath: guide.wisePath,
      figureName: guide.figureName,
      figureStory: guide.figureStory,
    );
  }

  static Future<ChatMessage?> _askGemini({
    required String userText,
    required bool crossroadsMode,
    required String apiKey,
    required String time,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
    );

    final systemInstruction = crossroadsMode
        ? 'Eres Palabra Viva, un consejero bíblico cercano, empático y práctico en español. '
            'Responde SOLO con un objeto JSON válido sin bloques markdown, con las claves exactas: '
            '"reply" (1 frase breve introduciendo el análisis), '
            '"impulsePath" (2 líneas directas sobre qué pasa si actúa por impulso en caliente), '
            '"wisePath" (2 líneas con una acción concreta y realista para hoy basada en la Biblia), '
            '"verseRef" (cita bíblica exacta, ej: Proverbios 15:1), '
            '"verseTeaching" (paráfrasis original y clara en español de la enseñanza de ese pasaje, sin copiar traducciones modernas con copyright), '
            '"figureName" (nombre de un personaje bíblico que vivió algo parecido), '
            '"figureStory" (máximo 2 líneas contando qué decidió y cómo terminó).'
        : 'Eres Palabra Viva, un amigo sabio y cercano que responde dudas y situaciones de la vida basándose en la Biblia, en español natural sin sermones largos. '
            'Responde SOLO con un objeto JSON válido sin bloques markdown, con las claves exactas: '
            '"reply" (2 o 3 líneas empáticas y claras respondiendo al usuario), '
            '"verseRef" (cita bíblica exacta, ej: Filipenses 4:6), '
            '"verseTeaching" (paráfrasis original y clara en español de la enseñanza de ese pasaje, sin copiar traducciones modernas con copyright).';

    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': '$systemInstruction\n\nMensaje del usuario: $userText'}
                ]
              }
            ],
            'generationConfig': {
              'temperature': 0.7,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) return null;

    final body = jsonDecode(response.body);
    final rawText =
        body['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString();
    if (rawText == null || rawText.isEmpty) return null;

    final cleaned = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final parsed = jsonDecode(cleaned) as Map<String, dynamic>;

    return ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      isUser: false,
      text: parsed['reply']?.toString() ?? 'Aquí tienes una guía bíblica:',
      time: time,
      verseRef: parsed['verseRef']?.toString() ?? 'Salmos 119:105',
      verseTeaching: parsed['verseTeaching']?.toString() ??
          'La sabiduría de Dios ilumina el paso siguiente cuando el camino parece oscuro.',
      isCrossroads: crossroadsMode,
      impulsePath: parsed['impulsePath']?.toString(),
      wisePath: parsed['wisePath']?.toString(),
      figureName: parsed['figureName']?.toString(),
      figureStory: parsed['figureStory']?.toString(),
    );
  }
}

// ==================== PANTALLA PRINCIPAL ====================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  bool _crossroadsMode = false;
  bool _isTyping = false;
  String _apiKey = '';
  int _capsuleSubTab = 0; // 0: Cápsulas activas, 1: Superados, 2: Guardados

  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessage> _messages = [];
  List<PrayerCapsule> _capsules = [];
  List<SavedTeaching> _savedList = [];

  @override
  void initState() {
    super.initState();
    _loadStorage();
    _initWelcomeChat();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initWelcomeChat() {
    _messages.add(
      ChatMessage(
        id: 'welcome_1',
        isUser: false,
        text:
            '¡Hola! Pregúntame lo que tengas en mente o activa el Modo Encrucijada si estás frente a una decisión difícil y quieres ver los dos caminos.',
        time: _nowTime(),
        verseRef: 'Filipenses 4:6',
        verseTeaching:
            'No te dejes consumir por la preocupación; lleva cada inquietud a Dios con sinceridad y gratitud, y su paz cuidará tu mente.',
      ),
    );
  }

  Future<void> _loadStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final capJson = prefs.getString('pv_capsules');
    final savedJson = prefs.getString('pv_saved');
    final key = prefs.getString('pv_api_key') ?? '';

    if (!mounted) return;
    setState(() {
      _apiKey = key;
      if (capJson != null) {
        final list = jsonDecode(capJson) as List;
        _capsules = list.map((e) => PrayerCapsule.fromJson(e)).toList();
      }
      if (savedJson != null) {
        final list = jsonDecode(savedJson) as List;
        _savedList = list.map((e) => SavedTeaching.fromJson(e)).toList();
      }
    });
  }

  Future<void> _saveStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'pv_capsules',
      jsonEncode(_capsules.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      'pv_saved',
      jsonEncode(_savedList.map((e) => e.toJson()).toList()),
    );
    await prefs.setString('pv_api_key', _apiKey);
  }

  String _nowTime() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatDate(DateTime dt) {
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? presetText, bool? forceCrossroads]) async {
    final text = (presetText ?? _inputController.text).trim();
    if (text.isEmpty || _isTyping) return;

    final useCrossroads = forceCrossroads ?? _crossroadsMode;
    _inputController.clear();

    setState(() {
      _messages.add(
        ChatMessage(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          isUser: true,
          text: text,
          time: _nowTime(),
        ),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    await Future.delayed(const Duration(milliseconds: 450));
    final reply = await BibleBrain.generateReply(
      userText: text,
      crossroadsMode: useCrossroads,
      apiKey: _apiKey,
      time: _nowTime(),
    );

    if (!mounted) return;
    setState(() {
      _messages.add(reply);
      _isTyping = false;
    });
    _scrollToBottom();
  }

  void _saveTeachingCard(String verseRef, String teaching) {
    final already = _savedList.any((e) => e.verseRef == verseRef);
    if (already) {
      _showSnack('Ya está en tus guardados');
      return;
    }
    setState(() {
      _savedList.insert(
        0,
        SavedTeaching(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          verseRef: verseRef,
          teaching: teaching,
          savedDate: _formatDate(DateTime.now()),
        ),
      );
    });
    _saveStorage();
    _showSnack('Guardado en tu colección');
  }

  void _copyText(String text) {
    Clipboard.setData(ClipboardData(text: text));
    _showSnack('Copiado al portapapeles');
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: kBg, fontWeight: FontWeight.w600)),
        backgroundColor: kGold,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openCapsuleCreator({
    required String verseRef,
    required String teaching,
    String? initialSituation,
    String? chosenStep,
  }) {
    final situationCtrl = TextEditingController(
      text: initialSituation ?? _lastUserMessageText(),
    );
    int selectedDays = 7;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.hourglass_top_rounded, color: kGold, size: 22),
                      const SizedBox(width: 10),
                      const Text(
                        'Guardar en Cápsula de Oración',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: kTextPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Guarda lo que estás pasando hoy. Cuando pase el plazo, volverás a verla para contar cómo saliste adelante.',
                    style: TextStyle(color: kTextSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: situationCtrl,
                    maxLines: 2,
                    style: const TextStyle(color: kTextPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: '¿Qué estás viviendo o pidiendo hoy?',
                      labelStyle: const TextStyle(color: kTextSecondary),
                      filled: true,
                      fillColor: kBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: kGold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '¿Cuándo quieres que te la recuerde?',
                    style: TextStyle(color: kTextPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _durationChip('1 semana', 7, selectedDays, (d) {
                        setSheetState(() => selectedDays = d);
                      }),
                      const SizedBox(width: 8),
                      _durationChip('1 mes', 30, selectedDays, (d) {
                        setSheetState(() => selectedDays = d);
                      }),
                      const SizedBox(width: 8),
                      _durationChip('3 meses', 90, selectedDays, (d) {
                        setSheetState(() => selectedDays = d);
                      }),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGold,
                        foregroundColor: kBg,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        final now = DateTime.now();
                        final sit = situationCtrl.text.trim().isEmpty
                            ? 'Momento de reflexión con $verseRef'
                            : situationCtrl.text.trim();
                        setState(() {
                          _capsules.insert(
                            0,
                            PrayerCapsule(
                              id: now.microsecondsSinceEpoch.toString(),
                              situation: sit,
                              verseRef: verseRef,
                              teaching: teaching,
                              chosenStep: chosenStep,
                              createdAt: now,
                              unlockAt: now.add(Duration(days: selectedDays)),
                            ),
                          );
                        });
                        _saveStorage();
                        Navigator.pop(ctx);
                        _showSnack('Sellada en tu Cápsula por $selectedDays días');
                      },
                      icon: const Icon(Icons.lock_clock_rounded, size: 18),
                      label: const Text(
                        'Sellar en mi Cápsula',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _durationChip(
    String label,
    int days,
    int current,
    ValueChanged<int> onTap,
  ) {
    final active = days == current;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(days),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? kGold.withAlpha(35) : kBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? kGold : kBorder),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? kGold : kTextSecondary,
              fontSize: 13,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  String _lastUserMessageText() {
    for (int i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].isUser) return _messages[i].text;
    }
    return '';
  }

  void _openCapsuleReflectionDialog(PrayerCapsule capsule) {
    final noteCtrl = TextEditingController(text: capsule.outcomeNote ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: kGold, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                '¿Al final cómo te fue?',
                style: TextStyle(color: kTextPrimary, fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'El ${_formatDate(capsule.createdAt)} anotaste:',
                style: const TextStyle(color: kTextSecondary, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kBorder),
                ),
                child: Text(
                  '"${capsule.situation}"',
                  style: const TextStyle(color: kTextPrimary, fontSize: 13),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Cita que te acompañó: ${capsule.verseRef}',
                style: const TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                style: const TextStyle(color: kTextPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Escribe en un par de líneas qué pasó o qué aprendiste...',
                  hintStyle: const TextStyle(color: kTextSecondary, fontSize: 13),
                  filled: true,
                  fillColor: kBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: kBorder),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Luego', style: TextStyle(color: kTextSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kSuccessAccent,
              foregroundColor: kBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final idx = _capsules.indexWhere((c) => c.id == capsule.id);
              if (idx != -1) {
                setState(() {
                  _capsules[idx] = capsule.copyWith(
                    isOvercome: true,
                    outcomeNote: noteCtrl.text.trim().isEmpty
                        ? 'Logré superar esta etapa y seguir adelante.'
                        : noteCtrl.text.trim(),
                    overcomeAt: DateTime.now(),
                  );
                });
                _saveStorage();
              }
              Navigator.pop(ctx);
              _showSnack('¡Marcado como Superado en tu diario!');
            },
            child: const Text('Marcar Superado', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openSettingsSheet() {
    final keyCtrl = TextEditingController(text: _apiKey);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Opciones de Palabra Viva',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kTextPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'La app ya funciona sin internet con su guía integrada. Si quieres respuestas ilimitadas con IA, pega abajo tu clave gratis de Google AI Studio (Gemini):',
              style: TextStyle(color: kTextSecondary, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: keyCtrl,
              obscureText: true,
              style: const TextStyle(color: kTextPrimary, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Gemini API Key (opcional)',
                labelStyle: const TextStyle(color: kTextSecondary),
                filled: true,
                fillColor: kBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: kBorder),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kTextSecondary,
                      side: const BorderSide(color: kBorder),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      setState(() {
                        _messages.clear();
                        _initWelcomeChat();
                      });
                      Navigator.pop(ctx);
                      _showSnack('Chat reiniciado');
                    },
                    child: const Text('Limpiar chat'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kGold,
                      foregroundColor: kBg,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      setState(() => _apiKey = keyCtrl.text.trim());
                      _saveStorage();
                      Navigator.pop(ctx);
                      _showSnack(
                        _apiKey.isEmpty
                            ? 'Modo offline activado'
                            : 'IA conectada correctamente',
                      );
                    },
                    child: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==================== BUILD PRINCIPAL ====================

  @override
  Widget build(BuildContext context) {
    final readyCount = _capsules
        .where((c) => !c.isOvercome && DateTime.now().isAfter(c.unlockAt))
        .length;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Container(
          decoration: const BoxDecoration(
            color: kBg,
            border: Border(bottom: BorderSide(color: kBorder, width: 0.8)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: kGoldBg,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: kGold.withAlpha(80)),
                    ),
                    child: const Icon(Icons.menu_book_rounded, color: kGold, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Palabra Viva',
                        style: TextStyle(
                          color: kTextPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _crossroadsMode && _selectedTab == 0
                            ? 'Modo Encrucijada activo'
                            : 'Chat Bíblico',
                        style: TextStyle(
                          color: _crossroadsMode && _selectedTab == 0
                              ? kGold
                              : kGold.withAlpha(200),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Ir a Cápsula y Guardados',
                    onPressed: () => setState(() => _selectedTab = 2),
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.bookmark_border_rounded, color: kTextSecondary),
                        if (readyCount > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: kGold,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Opciones',
                    onPressed: _openSettingsSheet,
                    icon: const Icon(Icons.more_horiz_rounded, color: kTextSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _buildChatTab(),
          _buildBibleGuideTab(),
          _buildCapsuleTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: kBg,
          border: Border(top: BorderSide(color: kBorder, width: 0.8)),
        ),
        child: NavigationBar(
          backgroundColor: kBg,
          indicatorColor: kGold.withAlpha(30),
          selectedIndex: _selectedTab,
          onDestinationSelected: (i) => setState(() => _selectedTab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded, color: kTextSecondary),
              selectedIcon: Icon(Icons.chat_bubble_rounded, color: kGold),
              label: 'Chat',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined, color: kTextSecondary),
              selectedIcon: Icon(Icons.menu_book_rounded, color: kGold),
              label: 'Biblia',
            ),
            NavigationDestination(
              icon: Icon(Icons.hourglass_empty_rounded, color: kTextSecondary),
              selectedIcon: Icon(Icons.hourglass_top_rounded, color: kGold),
              label: 'Cápsula',
            ),
          ],
        ),
      ),
    );
  }

  // ==================== PESTAÑA 1: CHAT + ENCRUCIJADA ====================

  Widget _buildChatTab() {
    return Column(
      children: [
        // Selector superior para alternar Chat Normal / Modo Encrucijada
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(
            children: [
              _modeTogglePill(
                label: 'Chat normal',
                icon: Icons.auto_awesome_rounded,
                active: !_crossroadsMode,
                onTap: () => setState(() => _crossroadsMode = false),
              ),
              const SizedBox(width: 8),
              _modeTogglePill(
                label: 'Modo Encrucijada',
                icon: Icons.alt_route_rounded,
                active: _crossroadsMode,
                onTap: () => setState(() => _crossroadsMode = true),
              ),
            ],
          ),
        ),

        // Lista de mensajes
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: _messages.length + (_isTyping ? 1 : 0),
            itemBuilder: (context, index) {
              if (_isTyping && index == _messages.length) {
                return _buildTypingIndicator();
              }
              return _buildMessageItem(_messages[index]);
            },
          ),
        ),

        // Chips de sugerencias rápidas (igual que en el diseño)
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: [
              _quickChip(Icons.auto_awesome, 'Versículo del día', () {
                _sendMessage('Dame un versículo del día para tener paz', false);
              }),
              _quickChip(Icons.alt_route_rounded, 'Tengo un dilema', () {
                setState(() => _crossroadsMode = true);
                _sendMessage(
                  'Alguien me falló y tengo ganas de responderle feo, ¿qué hago?',
                  true,
                );
              }),
              _quickChip(Icons.favorite_border_rounded, 'Siento ansiedad', () {
                _sendMessage(
                  '¿Qué dice la Biblia cuando siento ansiedad o preocupación?',
                  false,
                );
              }),
              _quickChip(Icons.school_outlined, 'Miedo a fallar', () {
                _sendMessage(
                  'Tengo miedo de fallar en mis metas y estudios, necesito consejo',
                  false,
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Barra inferior para escribir
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _crossroadsMode = !_crossroadsMode),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _crossroadsMode ? kGold.withAlpha(35) : kSurface,
                    shape: BoxShape.circle,
                    border: Border.all(color: _crossroadsMode ? kGold : kBorder),
                  ),
                  child: Icon(
                    Icons.alt_route_rounded,
                    color: _crossroadsMode ? kGold : kTextSecondary,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _inputController,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  style: const TextStyle(color: kTextPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: _crossroadsMode
                        ? 'Cuéntame tu dilema para ver los 2 caminos...'
                        : 'Pregunta algo sobre la Biblia...',
                    hintStyle: const TextStyle(color: kTextSecondary, fontSize: 14),
                    filled: true,
                    fillColor: kSurface,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: kBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                        color: _crossroadsMode ? kGold.withAlpha(140) : kBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: kGold),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _sendMessage(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: kGold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.send_rounded, color: kBg, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _modeTogglePill({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? kGoldBg : kSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? kGold : kBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: active ? kGold : kTextSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? kGold : kTextSecondary,
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickChip(IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 14, color: kGold),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(color: kTextPrimary, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: const Text(
          'Pensando una respuesta...',
          style: TextStyle(color: kTextSecondary, fontSize: 13, fontStyle: FontStyle.italic),
        ),
      ),
    );
  }

  Widget _buildMessageItem(ChatMessage msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.80,
          ),
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 9),
          decoration: BoxDecoration(
            color: kUserBubble,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
            border: Border.all(color: kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                msg.text,
                style: const TextStyle(color: kTextPrimary, fontSize: 14.5, height: 1.38),
              ),
              const SizedBox(height: 4),
              Text(
                msg.time,
                style: const TextStyle(color: kTextSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Burbuja del asistente
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.88,
            ),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: kGoldBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        msg.isCrossroads
                            ? Icons.alt_route_rounded
                            : Icons.auto_awesome,
                        color: kGold,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        msg.isCrossroads ? 'Modo Encrucijada' : 'Palabra Viva',
                        style: const TextStyle(
                          color: kGold,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  msg.text,
                  style: const TextStyle(color: kTextPrimary, fontSize: 14.5, height: 1.42),
                ),
              ],
            ),
          ),

          // Tarjeta especial de Modo Encrucijada (dos caminos + personaje bíblico)
          if (msg.isCrossroads &&
              msg.impulsePath != null &&
              msg.wisePath != null) ...[
            const SizedBox(height: 10),
            _buildCrossroadsCard(msg),
          ] else if (msg.verseRef != null && msg.verseTeaching != null) ...[
            // Tarjeta bíblica dorada igual a la imagen
            const SizedBox(height: 10),
            _buildVerseCard(
              verseRef: msg.verseRef!,
              teaching: msg.verseTeaching!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVerseCard({
    required String verseRef,
    required String teaching,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Container(
        decoration: BoxDecoration(
          color: kGoldBg,
          border: Border.all(color: kGold.withAlpha(75)),
          borderRadius: BorderRadius.circular(15),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: kGold),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 14, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        teaching,
                        style: const TextStyle(
                          color: kTextPrimary,
                          fontFamily: 'serif',
                          fontStyle: FontStyle.italic,
                          fontSize: 15,
                          height: 1.48,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            verseRef,
                            style: const TextStyle(
                              color: kGold,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          _cardIconBtn(
                            icon: Icons.hourglass_top_rounded,
                            tooltip: 'Guardar en Cápsula',
                            onTap: () => _openCapsuleCreator(
                              verseRef: verseRef,
                              teaching: teaching,
                            ),
                          ),
                          const SizedBox(width: 4),
                          _cardIconBtn(
                            icon: Icons.bookmark_border_rounded,
                            tooltip: 'Guardar cita',
                            onTap: () => _saveTeachingCard(verseRef, teaching),
                          ),
                          const SizedBox(width: 4),
                          _cardIconBtn(
                            icon: Icons.copy_rounded,
                            tooltip: 'Copiar',
                            onTap: () => _copyText('$teaching ($verseRef)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCrossroadsCard(ChatMessage msg) {
    return Container(
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kGold.withAlpha(85)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Camino 1: El impulso
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kImpulseBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kImpulseAccent.withAlpha(80)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.flash_on_rounded, color: kImpulseAccent, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Camino del impulso',
                      style: TextStyle(
                        color: kImpulseAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  msg.impulsePath ?? '',
                  style: const TextStyle(color: kTextPrimary, fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Camino 2: El camino sabio
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kGoldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kGold.withAlpha(110)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.explore_rounded, color: kGold, size: 16),
                    const SizedBox(width: 6),
                    const Text(
                      'Camino sabio (para hoy)',
                      style: TextStyle(
                        color: kGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const Spacer(),
                    if (msg.verseRef != null)
                      Text(
                        msg.verseRef!,
                        style: const TextStyle(
                          color: kGold,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  msg.wisePath ?? '',
                  style: const TextStyle(color: kTextPrimary, fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),

          // Alguien ya estuvo ahí
          if (msg.figureName != null && msg.figureStory != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alguien ya estuvo ahí: ${msg.figureName}',
                    style: const TextStyle(
                      color: kTextPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    msg.figureStory!,
                    style: const TextStyle(color: kTextSecondary, fontSize: 13, height: 1.38),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: kBg,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => _openCapsuleCreator(
                verseRef: msg.verseRef ?? 'Proverbios 3:5',
                teaching: msg.verseTeaching ?? msg.wisePath ?? '',
                chosenStep: msg.wisePath,
              ),
              icon: const Icon(Icons.hourglass_top_rounded, size: 17),
              label: const Text(
                'Intentar el camino sabio y guardar en Cápsula',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardIconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Tooltip(
        message: tooltip,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: kTextSecondary),
        ),
      ),
    );
  }

  // ==================== PESTAÑA 2: BIBLIA / GUÍA OFFLINE ====================

  Widget _buildBibleGuideTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: BibleBrain.guides.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Guía Bíblica para la vida diaria',
                  style: TextStyle(
                    color: kTextPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Disponible sin internet. Toca cualquier tema para leerlo o llevarlo directo al chat.',
                  style: TextStyle(color: kTextSecondary, fontSize: 13),
                ),
              ],
            ),
          );
        }

        final g = BibleBrain.guides[index - 1];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: kGoldBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      g.category,
                      style: const TextStyle(
                        color: kGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    g.verseRef,
                    style: const TextStyle(color: kGold, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                g.title,
                style: const TextStyle(
                  color: kTextPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                g.verseTeaching,
                style: const TextStyle(
                  color: kTextSecondary,
                  fontFamily: 'serif',
                  fontStyle: FontStyle.italic,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedTab = 0;
                        _crossroadsMode = false;
                      });
                      _sendMessage('Explícame sobre ${g.title.toLowerCase()}', false);
                    },
                    icon: const Icon(Icons.chat_bubble_outline, size: 15, color: kGold),
                    label: const Text('Hablar de esto', style: TextStyle(color: kGold, fontSize: 12.5)),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => _openCapsuleCreator(
                      verseRef: g.verseRef,
                      teaching: g.verseTeaching,
                      initialSituation: g.title,
                    ),
                    icon: const Icon(Icons.hourglass_top_rounded, size: 18, color: kTextSecondary),
                    tooltip: 'Guardar en Cápsula',
                  ),
                  IconButton(
                    onPressed: () => _saveTeachingCard(g.verseRef, g.verseTeaching),
                    icon: const Icon(Icons.bookmark_border_rounded, size: 19, color: kTextSecondary),
                    tooltip: 'Guardar',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ==================== PESTAÑA 3: CÁPSULA DE ORACIÓN Y GUARDADOS ====================

  Widget _buildCapsuleTab() {
    final activeCapsules = _capsules.where((c) => !c.isOvercome).toList();
    final overcomeCapsules = _capsules.where((c) => c.isOvercome).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              _subTabChip('Activas (${activeCapsules.length})', 0),
              const SizedBox(width: 8),
              _subTabChip('Superados (${overcomeCapsules.length})', 1),
              const SizedBox(width: 8),
              _subTabChip('Guardados (${_savedList.length})', 2),
            ],
          ),
        ),
        Expanded(
          child: _capsuleSubTab == 0
              ? _buildActiveCapsulesList(activeCapsules)
              : _capsuleSubTab == 1
                  ? _buildOvercomeList(overcomeCapsules)
                  : _buildSavedVersesList(),
        ),
      ],
    );
  }

  Widget _subTabChip(String label, int index) {
    final active = _capsuleSubTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _capsuleSubTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? kGoldBg : kSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? kGold : kBorder),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? kGold : kTextSecondary,
              fontSize: 12,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveCapsulesList(List<PrayerCapsule> items) {
    if (items.isEmpty) {
      return _emptyState(
        icon: Icons.hourglass_empty_rounded,
        title: 'Tu Cápsula está vacía',
        subtitle:
            'Cuando el chat te dé un consejo o elijas un camino en Modo Encrucijada, toca el reloj de arena para sellarlo aquí y ver con el tiempo cómo lo superaste.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final c = items[index];
        final daysLeft = c.unlockAt.difference(DateTime.now()).inDays;
        final isReady = daysLeft <= 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isReady ? kGold : kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isReady ? kGold.withAlpha(40) : kBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isReady
                          ? '¡Lista para abrir!'
                          : 'Se abre en ${daysLeft + 1} días',
                      style: TextStyle(
                        color: isReady ? kGold : kTextSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDate(c.createdAt),
                    style: const TextStyle(color: kTextSecondary, fontSize: 11.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                c.situation,
                style: const TextStyle(
                  color: kTextPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (c.chosenStep != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Paso elegido: ${c.chosenStep}',
                  style: const TextStyle(color: kTextSecondary, fontSize: 13),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                '${c.verseRef} — ${c.teaching}',
                style: const TextStyle(
                  color: kGold,
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kGold,
                    side: BorderSide(color: kGold.withAlpha(140)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _openCapsuleReflectionDialog(c),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: Text(
                    isReady ? 'Abrir y contar cómo me fue' : 'Ya lo superé — abrir ahora',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOvercomeList(List<PrayerCapsule> items) {
    if (items.isEmpty) {
      return _emptyState(
        icon: Icons.emoji_events_outlined,
        title: 'Tu diario de victorias',
        subtitle:
            'Cada cápsula que marques como Superada aparecerá aquí para recordarte en días difíciles todas las veces que lograste salir adelante.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final c = items[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kSuccessAccent.withAlpha(110)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_rounded, color: kSuccessAccent, size: 18),
                  const SizedBox(width: 6),
                  const Text(
                    'SUPERADO',
                    style: TextStyle(
                      color: kSuccessAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDate(c.overcomeAt ?? c.createdAt),
                    style: const TextStyle(color: kTextSecondary, fontSize: 11.5),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Lo que sentías: ${c.situation}',
                style: const TextStyle(color: kTextSecondary, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                c.outcomeNote ?? '',
                style: const TextStyle(
                  color: kTextPrimary,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Cita que te sostuvo: ${c.verseRef}',
                style: const TextStyle(color: kGold, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSavedVersesList() {
    if (_savedList.isEmpty) {
      return _emptyState(
        icon: Icons.bookmark_border_rounded,
        title: 'Aún no tienes citas guardadas',
        subtitle:
            'Toca el ícono de marcador en cualquier tarjeta dorada del chat o de la guía bíblica para tenerla siempre a mano.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _savedList.length,
      itemBuilder: (context, index) {
        final item = _savedList[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildVerseCard(
            verseRef: item.verseRef,
            teaching: item.teaching,
          ),
        );
      },
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: kGold.withAlpha(160), size: 46),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kTextPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kTextSecondary, fontSize: 13.5, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
