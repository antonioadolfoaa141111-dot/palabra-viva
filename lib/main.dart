import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef JsonMap = Map<String, dynamic>;

// Se inyecta automáticamente desde GitHub Secrets al compilar el APK
const String kEmbeddedApiKey = String.fromEnvironment(
  'GEMINI_API_KEY',
  defaultValue: '',
);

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

// Paleta visual aprobada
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
  final bool isError;
  final String text;
  final String time;
  final String? verseRef;
  final String? verseText;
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
    this.isError = false,
    this.verseRef,
    this.verseText,
    this.isCrossroads = false,
    this.impulsePath,
    this.wisePath,
    this.figureName,
    this.figureStory,
  });
}

class SavedVerse {
  final String id;
  final String verseRef;
  final String verseText;
  final String savedDate;

  SavedVerse({
    required this.id,
    required this.verseRef,
    required this.verseText,
    required this.savedDate,
  });

  JsonMap toJson() => {
        'id': id,
        'verseRef': verseRef,
        'verseText': verseText,
        'savedDate': savedDate,
      };

  factory SavedVerse.fromJson(JsonMap json) => SavedVerse(
        id: json['id']?.toString() ?? '',
        verseRef: json['verseRef']?.toString() ?? '',
        verseText: json['verseText']?.toString() ?? '',
        savedDate: json['savedDate']?.toString() ?? '',
      );
}

class PrayerCapsule {
  final String id;
  final String situation;
  final String verseRef;
  final String verseText;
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
    required this.verseText,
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
      verseText: verseText,
      chosenStep: chosenStep,
      createdAt: createdAt,
      unlockAt: unlockAt,
      isOvercome: isOvercome ?? this.isOvercome,
      outcomeNote: outcomeNote ?? this.outcomeNote,
      overcomeAt: overcomeAt ?? this.overcomeAt,
    );
  }

  JsonMap toJson() => {
        'id': id,
        'situation': situation,
        'verseRef': verseRef,
        'verseText': verseText,
        'chosenStep': chosenStep,
        'createdAt': createdAt.toIso8601String(),
        'unlockAt': unlockAt.toIso8601String(),
        'isOvercome': isOvercome,
        'outcomeNote': outcomeNote,
        'overcomeAt': overcomeAt?.toIso8601String(),
      };

  factory PrayerCapsule.fromJson(JsonMap json) => PrayerCapsule(
        id: json['id']?.toString() ?? '',
        situation: json['situation']?.toString() ?? '',
        verseRef: json['verseRef']?.toString() ?? '',
        verseText: json['verseText']?.toString() ?? '',
        chosenStep: json['chosenStep']?.toString(),
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
                DateTime.now(),
        unlockAt:
            DateTime.tryParse(json['unlockAt']?.toString() ?? '') ??
                DateTime.now(),
        isOvercome: json['isOvercome'] == true,
        outcomeNote: json['outcomeNote']?.toString(),
        overcomeAt: json['overcomeAt'] != null
            ? DateTime.tryParse(json['overcomeAt'].toString())
            : null,
      );
}

class QuickBibleTopic {
  final String category;
  final String title;
  final String verseRef;
  final String summary;

  const QuickBibleTopic({
    required this.category,
    required this.title,
    required this.verseRef,
    required this.summary,
  });
}

// ==================== CONEXIÓN REAL CON GEMINI ====================

class BibleAiService {
  static const List<String> _models = [
    'gemini-flash-latest',
    'gemini-3.8-flash',
    'gemini-3.5-flash-lite',
  ];

  static const List<QuickBibleTopic> topics = [
    QuickBibleTopic(
      category: 'Paz mental',
      title: 'Ansiedad y preocupaciones',
      verseRef: 'Filipenses 4:6-7',
      summary:
          'No cargues tus preocupaciones en silencio: preséntalas a Dios en oración con gratitud, y su paz cuidará tu mente y tu corazón.',
    ),
    QuickBibleTopic(
      category: 'Relaciones',
      title: 'Cuando tienes ganas de responder con rabia',
      verseRef: 'Proverbios 15:1',
      summary:
          'Una respuesta calmada apaga la tensión de una pelea, mientras que las palabras hirientes solo hacen el incendio más grande.',
    ),
    QuickBibleTopic(
      category: 'Ánimo',
      title: 'Días de tristeza o bajón',
      verseRef: 'Salmos 34:18',
      summary:
          'Dios está especialmente cerca de quienes tienen el corazón herido y sostiene a los que sienten que ya no pueden más.',
    ),
    QuickBibleTopic(
      category: 'Decisiones',
      title: 'Pedir claridad antes de elegir',
      verseRef: 'Santiago 1:5',
      summary:
          'Si no sabes qué camino tomar, pídele sabiduría a Dios con confianza; Él la da con generosidad y sin reproches.',
    ),
    QuickBibleTopic(
      category: 'Sanidad',
      title: 'Perdonar y soltar el rencor',
      verseRef: 'Colosenses 3:13',
      summary:
          'Ten paciencia con los errores ajenos y decide perdonar para liberar tu corazón del rencor.',
    ),
    QuickBibleTopic(
      category: 'Propósito',
      title: 'Valentía frente a retos y estudios',
      verseRef: 'Josué 1:9',
      summary:
          'Sé valiente y firme; no dejes que el miedo ni el desánimo te frenen porque no caminas solo.',
    ),
    QuickBibleTopic(
      category: 'Carácter',
      title: 'Tentación y presión de grupo',
      verseRef: '1 Corintios 10:13',
      summary:
          'Ninguna prueba es imposible de superar: en medio de la presión siempre existe una salida limpia para mantenerte firme.',
    ),
    QuickBibleTopic(
      category: 'Afecto',
      title: 'Amor sano, pareja y amistad',
      verseRef: '1 Corintios 13:4-5',
      summary:
          'El amor verdadero se nota en la paciencia, la bondad y el respeto diario, lejos de los celos y el egoísmo.',
    ),
  ];

  static Future<ChatMessage> sendToGemini({
    required List<ChatMessage> history,
    required String userText,
    required bool crossroadsMode,
    required String apiKey,
    required String time,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      return ChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        isUser: false,
        isError: true,
        text:
            'Todavía no hay una API Key configurada. Toca los tres punticos (...) arriba a la derecha para pegarla, o agrégala en GitHub Secrets como GEMINI_API_KEY.',
        time: time,
      );
    }

    final systemPrompt = crossroadsMode
        ? '''
Eres Palabra Viva, un amigo sabio y consejero bíblico en español. Hablas con cercanía, claridad y empatía, sin sonar robótico ni dar sermones largos.
El usuario activó el MODO ENCRUCIJADA porque tiene un dilema o decisión real.
Responde SIEMPRE en español y devuelve ÚNICAMENTE un objeto JSON válido con estas claves exactas:
- "reply": 1 o 2 frases cercanas reconociendo su situación e introduciendo los dos caminos.
- "impulsePath": 2 frases directas y realistas sobre qué suele pasar si actúa por impulso en caliente.
- "wisePath": 2 frases con una acción concreta y práctica que puede hacer hoy mismo basada en la Biblia.
- "verseRef": cita bíblica exacta que mejor encaja con la situación (ej. "Proverbios 15:1").
- "verseText": texto breve y claro en español de ese versículo (fiel al pasaje bíblico).
- "figureName": nombre de un personaje bíblico que vivió un dilema parecido.
- "figureStory": máximo 2 frases contando qué decidió ese personaje y cómo terminó su historia.
'''
        : '''
Eres Palabra Viva, un chat bíblico cercano, humano y claro en español. Respondes preguntas sobre la Biblia, dudas de fe o situaciones de la vida diaria como un amigo sabio: directo, empático y sin sermones aburridos.
Si el usuario hace una pregunta de seguimiento, ten en cuenta la conversación anterior.
Responde SIEMPRE en español y devuelve ÚNICAMENTE un objeto JSON válido con estas claves exactas:
- "reply": respuesta clara, natural y útil de 2 a 4 líneas respondiendo exactamente lo que preguntó el usuario.
- "verseRef": cita bíblica exacta relacionada con su pregunta (ej. "Filipenses 4:6-7"). Si el usuario solo saludó brevemente, igual ofrece una cita bonita de bienvenida.
- "verseText": texto breve y claro en español de ese versículo (fiel al pasaje bíblico).
''';

    final List<JsonMap> contents = [];
    final recent =
        history.where((m) => !m.isError && m.id != 'welcome_1').toList();
    final slice =
        recent.length > 10 ? recent.sublist(recent.length - 10) : recent;

    for (final m in slice) {
      if (m.isUser) {
        contents.add({
          'role': 'user',
          'parts': [
            {'text': m.text}
          ],
        });
      } else if (contents.isNotEmpty) {
        final summary = m.verseRef != null
            ? '${m.text} (Cita usada: ${m.verseRef})'
            : m.text;
        contents.add({
          'role': 'model',
          'parts': [
            {'text': summary}
          ],
        });
      }
    }

    if (contents.isEmpty || contents.last['role'] != 'user') {
      contents.add({
        'role': 'user',
        'parts': [
          {'text': userText}
        ],
      });
    }

    String lastError = 'No pude conectar con la IA.';

    for (final model in _models) {
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$cleanKey',
        );

        final response = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'system_instruction': {
                  'parts': [
                    {'text': systemPrompt}
                  ]
                },
                'contents': contents,
                'generationConfig': {
                  'temperature': 0.7,
                  'responseMimeType': 'application/json',
                },
              }),
            )
            .timeout(const Duration(seconds: 22));

        if (response.statusCode == 200) {
          final body = jsonDecode(response.body) as JsonMap;
          final rawText = body['candidates']?[0]?['content']?['parts']?[0]
                  ?['text']
              ?.toString();

          if (rawText != null && rawText.trim().isNotEmpty) {
            return _parseModelReply(
              rawText: rawText,
              crossroadsMode: crossroadsMode,
              time: time,
            );
          }
        } else if (response.statusCode == 400 || response.statusCode == 403) {
          lastError =
              'La API Key no fue aceptada por Google (error ${response.statusCode}). Revisa en (...) que esté bien copiada y sin espacios.';
          break;
        } else if (response.statusCode == 429) {
          lastError =
              'Llegaste al límite momentáneo del plan gratuito de Gemini. Espera un minutico e intenta de nuevo.';
          continue;
        } else {
          lastError = 'El servidor respondió con error ${response.statusCode}.';
          continue;
        }
      } on TimeoutException {
        lastError =
            'La conexión tardó demasiado. Revisa tu internet e inténtalo otra vez.';
      } catch (_) {
        lastError =
            'Sin conexión a internet o no se pudo contactar a Gemini. Revisa tu red e intenta de nuevo.';
      }
    }

    return ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      isUser: false,
      isError: true,
      text: lastError,
      time: time,
    );
  }

  static ChatMessage _parseModelReply({
    required String rawText,
    required bool crossroadsMode,
    required String time,
  }) {
    try {
      String cleaned = rawText
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final start = cleaned.indexOf('{');
      final end = cleaned.lastIndexOf('}');
      if (start != -1 && end != -1 && end > start) {
        cleaned = cleaned.substring(start, end + 1);
      }

      final parsed = jsonDecode(cleaned) as JsonMap;
      final reply = parsed['reply']?.toString().trim();
      final verseRef = parsed['verseRef']?.toString().trim();
      final verseText = parsed['verseText']?.toString().trim();

      return ChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        isUser: false,
        text: (reply != null && reply.isNotEmpty)
            ? reply
            : 'Aquí tienes una guía basada en la Biblia:',
        time: time,
        verseRef: (verseRef != null && verseRef.isNotEmpty) ? verseRef : null,
        verseText: (verseText != null && verseText.isNotEmpty) ? verseText : null,
        isCrossroads: crossroadsMode,
        impulsePath: parsed['impulsePath']?.toString().trim(),
        wisePath: parsed['wisePath']?.toString().trim(),
        figureName: parsed['figureName']?.toString().trim(),
        figureStory: parsed['figureStory']?.toString().trim(),
      );
    } catch (_) {
      return ChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        isUser: false,
        text: rawText.trim(),
        time: time,
      );
    }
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
  String _apiKey = kEmbeddedApiKey;
  int _capsuleSubTab = 0;

  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessage> _messages = [];
  List<PrayerCapsule> _capsules = [];
  List<SavedVerse> _savedList = [];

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
            '¡Hola! Pregúntame cualquier duda sobre la Biblia o cuéntame qué estás pasando hoy. Si estás frente a una decisión difícil, activa el Modo Encrucijada para ver los dos caminos.',
        time: _nowTime(),
        verseRef: 'Filipenses 4:6',
        verseText:
            'No se inquieten por nada; más bien, en toda ocasión, con oración y ruego, presenten sus peticiones a Dios.',
      ),
    );
  }

  Future<void> _loadStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final capJson = prefs.getString('pv_capsules');
    final savedJson = prefs.getString('pv_saved');
    final localKey = prefs.getString('pv_api_key') ?? '';

    if (!mounted) return;
    setState(() {
      _apiKey = localKey.trim().isNotEmpty ? localKey.trim() : kEmbeddedApiKey;
      if (capJson != null) {
        final list = jsonDecode(capJson) as List;
        _capsules = list
            .map((e) => PrayerCapsule.fromJson(JsonMap.from(e as Map)))
            .toList();
      }
      if (savedJson != null) {
        final list = jsonDecode(savedJson) as List;
        _savedList = list
            .map((e) => SavedVerse.fromJson(JsonMap.from(e as Map)))
            .toList();
      }
    });
  }

  Future<void> _saveStorage({bool saveCustomKey = false, String? customKey}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'pv_capsules',
      jsonEncode(_capsules.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      'pv_saved',
      jsonEncode(_savedList.map((e) => e.toJson()).toList()),
    );
    if (saveCustomKey) {
      await prefs.setString('pv_api_key', customKey ?? '');
    }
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
          _scrollController.position.maxScrollExtent + 160,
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

    final userMsg = ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      isUser: true,
      text: text,
      time: _nowTime(),
    );

    setState(() {
      _messages.add(userMsg);
      _isTyping = true;
    });
    _scrollToBottom();

    final reply = await BibleAiService.sendToGemini(
      history: List<ChatMessage>.from(_messages),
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

  void _saveVerseCard(String verseRef, String verseText) {
    final already = _savedList.any((e) => e.verseRef == verseRef);
    if (already) {
      _showSnack('Ya está en tus guardados');
      return;
    }
    setState(() {
      _savedList.insert(
        0,
        SavedVerse(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          verseRef: verseRef,
          verseText: verseText,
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
        content: Text(
          msg,
          style: const TextStyle(color: kBg, fontWeight: FontWeight.w600),
        ),
        backgroundColor: kGold,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _lastUserMessageText() {
    for (int i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].isUser) return _messages[i].text;
    }
    return '';
  }

  void _openCapsuleCreator({
    required String verseRef,
    required String verseText,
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
                  const Row(
                    children: [
                      Icon(Icons.hourglass_top_rounded, color: kGold, size: 22),
                      SizedBox(width: 10),
                      Text(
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
                    'Guarda lo que estás pasando hoy. Cuando se cumpla el plazo, volverás a verla para contar cómo saliste adelante.',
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
                    '¿Cuándo quieres abrirla?',
                    style: TextStyle(
                      color: kTextPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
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
                            ? 'Momento de oración con $verseRef'
                            : situationCtrl.text.trim();
                        setState(() {
                          _capsules.insert(
                            0,
                            PrayerCapsule(
                              id: now.microsecondsSinceEpoch.toString(),
                              situation: sit,
                              verseRef: verseRef,
                              verseText: verseText,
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
                style: const TextStyle(
                  color: kGold,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                style: const TextStyle(color: kTextPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Escribe qué pasó o qué aprendiste...',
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
            child: const Text(
              'Marcar Superado',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _openSettingsSheet() {
    final keyCtrl = TextEditingController(
      text: _apiKey == kEmbeddedApiKey ? '' : _apiKey,
    );
    final hasKey = _apiKey.trim().isNotEmpty;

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
            Row(
              children: [
                const Text(
                  'Conexión con IA',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: kTextPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasKey
                        ? kSuccessAccent.withAlpha(35)
                        : kImpulseAccent.withAlpha(35),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hasKey ? 'Activa' : 'Sin clave',
                    style: TextStyle(
                      color: hasKey ? kSuccessAccent : kImpulseAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              kEmbeddedApiKey.isNotEmpty
                  ? 'Esta app ya trae tu API Key integrada desde GitHub. Si algún día quieres usar otra diferente sin recompilar, pégala aquí abajo:'
                  : 'Pega aquí tu API Key gratis de Google AI Studio (Gemini) para activar las respuestas reales del chat:',
              style: const TextStyle(color: kTextSecondary, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: keyCtrl,
              obscureText: true,
              style: const TextStyle(color: kTextPrimary, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Gemini API Key',
                hintText: kEmbeddedApiKey.isNotEmpty
                    ? 'Deja vacío para usar la integrada'
                    : 'AIza...',
                hintStyle: const TextStyle(color: kTextSecondary, fontSize: 13),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      final entered = keyCtrl.text.trim();
                      setState(() {
                        _apiKey =
                            entered.isNotEmpty ? entered : kEmbeddedApiKey;
                      });
                      _saveStorage(saveCustomKey: true, customKey: entered);
                      Navigator.pop(ctx);
                      _showSnack(
                        _apiKey.isNotEmpty
                            ? 'API Key lista para usar'
                            : 'Sin API Key configurada',
                      );
                    },
                    child: const Text(
                      'Guardar',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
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
    final hasKey = _apiKey.trim().isNotEmpty;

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
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: kGold,
                      size: 20,
                    ),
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
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: hasKey ? kSuccessAccent : kImpulseAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _crossroadsMode && _selectedTab == 0
                                ? 'Modo Encrucijada'
                                : (hasKey
                                    ? 'Chat Bíblico • IA activa'
                                    : 'Falta API Key'),
                            style: TextStyle(
                              color: kGold.withAlpha(220),
                              fontSize: 12,
                            ),
                          ),
                        ],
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
                        const Icon(
                          Icons.bookmark_border_rounded,
                          color: kTextSecondary,
                        ),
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
                    tooltip: 'Configurar API Key',
                    onPressed: _openSettingsSheet,
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: kTextSecondary,
                    ),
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
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: [
              _quickChip(Icons.auto_awesome, 'Versículo del día', () {
                _sendMessage(
                  'Dame un versículo del día con una reflexión corta para hoy',
                  false,
                );
              }),
              _quickChip(Icons.alt_route_rounded, 'Pedir consejo', () {
                setState(() => _crossroadsMode = true);
                _sendMessage(
                  'Alguien me falló y tengo ganas de responderle feo, ¿qué debería hacer?',
                  true,
                );
              }),
              _quickChip(Icons.menu_book_rounded, 'Explicar pasaje', () {
                _sendMessage(
                  'Explícame de forma sencilla qué significa Salmos 23',
                  false,
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),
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
          'Buscando sabiduría en la Biblia...',
          style: TextStyle(
            color: kTextSecondary,
            fontSize: 13,
            fontStyle: FontStyle.italic,
          ),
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
                style: const TextStyle(
                  color: kTextPrimary,
                  fontSize: 14.5,
                  height: 1.38,
                ),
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

    if (msg.isError) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kImpulseBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kImpulseAccent.withAlpha(110)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.wifi_off_rounded, color: kImpulseAccent, size: 17),
                SizedBox(width: 7),
                Text(
                  'Aviso de conexión',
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
              msg.text,
              style: const TextStyle(
                color: kTextPrimary,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            if (_apiKey.trim().isEmpty) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: _openSettingsSheet,
                style: TextButton.styleFrom(
                  foregroundColor: kGold,
                  padding: EdgeInsets.zero,
                ),
                child: const Text('Configurar API Key ahora →'),
              ),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                  style: const TextStyle(
                    color: kTextPrimary,
                    fontSize: 14.5,
                    height: 1.42,
                  ),
                ),
              ],
            ),
          ),
          if (msg.isCrossroads &&
              msg.impulsePath != null &&
              msg.wisePath != null) ...[
            const SizedBox(height: 10),
            _buildCrossroadsCard(msg),
          ] else if (msg.verseRef != null && msg.verseText != null) ...[
            const SizedBox(height: 10),
            _buildVerseCard(
              verseRef: msg.verseRef!,
              verseText: msg.verseText!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVerseCard({
    required String verseRef,
    required String verseText,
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
                        verseText,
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
                              verseText: verseText,
                            ),
                          ),
                          const SizedBox(width: 4),
                          _cardIconBtn(
                            icon: Icons.bookmark_border_rounded,
                            tooltip: 'Guardar versículo',
                            onTap: () => _saveVerseCard(verseRef, verseText),
                          ),
                          const SizedBox(width: 4),
                          _cardIconBtn(
                            icon: Icons.copy_rounded,
                            tooltip: 'Copiar',
                            onTap: () => _copyText('"$verseText" — $verseRef'),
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
                  style: const TextStyle(
                    color: kTextPrimary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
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
                  style: const TextStyle(
                    color: kTextPrimary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                if (msg.verseText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '"${msg.verseText}"',
                    style: const TextStyle(
                      color: kTextSecondary,
                      fontFamily: 'serif',
                      fontStyle: FontStyle.italic,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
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
                    style: const TextStyle(
                      color: kTextSecondary,
                      fontSize: 13,
                      height: 1.38,
                    ),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _openCapsuleCreator(
                verseRef: msg.verseRef ?? 'Proverbios 3:5',
                verseText: msg.verseText ?? msg.wisePath ?? '',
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

  // ==================== PESTAÑA 2: BIBLIA / GUÍA RÁPIDA ====================

  Widget _buildBibleGuideTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: BibleAiService.topics.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Guía Bíblica rápida',
                  style: TextStyle(
                    color: kTextPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Disponible sin internet. Toca "Profundizar en el chat" para hablar del tema con la IA.',
                  style: TextStyle(color: kTextSecondary, fontSize: 13),
                ),
              ],
            ),
          );
        }

        final t = BibleAiService.topics[index - 1];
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
                      t.category,
                      style: const TextStyle(
                        color: kGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    t.verseRef,
                    style: const TextStyle(
                      color: kGold,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                t.title,
                style: const TextStyle(
                  color: kTextPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.summary,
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
                      _sendMessage(
                        'Háblame más sobre ${t.title.toLowerCase()} según ${t.verseRef}',
                        false,
                      );
                    },
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      size: 15,
                      color: kGold,
                    ),
                    label: const Text(
                      'Profundizar en el chat',
                      style: TextStyle(color: kGold, fontSize: 12.5),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => _openCapsuleCreator(
                      verseRef: t.verseRef,
                      verseText: t.summary,
                      initialSituation: t.title,
                    ),
                    icon: const Icon(
                      Icons.hourglass_top_rounded,
                      size: 18,
                      color: kTextSecondary,
                    ),
                    tooltip: 'Guardar en Cápsula',
                  ),
                  IconButton(
                    onPressed: () => _saveVerseCard(t.verseRef, t.summary),
                    icon: const Icon(
                      Icons.bookmark_border_rounded,
                      size: 19,
                      color: kTextSecondary,
                    ),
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

  // ==================== PESTAÑA 3: CÁPSULA Y GUARDADOS ====================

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
                '${c.verseRef} — ${c.verseText}',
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _openCapsuleReflectionDialog(c),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: Text(
                    isReady
                        ? 'Abrir y contar cómo me fue'
                        : 'Ya lo superé — abrir ahora',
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
                style: const TextStyle(
                  color: kGold,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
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
        title: 'Aún no tienes versículos guardados',
        subtitle:
            'Toca el ícono de marcador en cualquier tarjeta dorada del chat para guardarla aquí.',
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
            verseText: item.verseText,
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
              style: const TextStyle(
                color: kTextSecondary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
