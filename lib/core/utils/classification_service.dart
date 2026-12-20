import 'dart:math' as math;

import 'package:google_mlkit_entity_extraction/google_mlkit_entity_extraction.dart';
import 'package:injectable/injectable.dart';
import '../enums/clip_type.dart';

class ExtractedEntityData {
  final String content;
  final String type;
  final int start;
  final int end;

  const ExtractedEntityData({
    required this.content,
    required this.type,
    required this.start,
    required this.end,
  });
}

class ClassificationResult {
  final ClipType type;
  final bool isSensitive;
  final double confidenceScore;
  final List<ExtractedEntityData> entities;

  const ClassificationResult({
    required this.type,
    this.isSensitive = false,
    this.confidenceScore = 1.0,
    this.entities = const [],
  });
}

@singleton
class ClassificationService {
  final EntityExtractor _entityExtractor = EntityExtractor(
    language: EntityExtractorLanguage.english,
  );

  // Regex Patterns
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9.]+@[a-zA-Z0-9]+\.[a-zA-Z]+',
  );
  static final RegExp _urlRegex = RegExp(
    r'^(https?:\/\/(?:www\.|(?!www))[a-zA-Z0-9][a-zA-Z0-9-]+[a-zA-Z0-9]\.[^\s]{2,}|www\.[a-zA-Z0-9][a-zA-Z0-9-]+[a-zA-Z0-9]\.[^\s]{2,}|https?:\/\/[a-zA-Z0-9]+\.[^\s]{2,})',
  );
  // Universal + Indonesian Phone Support
  static final RegExp _phoneRegex = RegExp(
     r'(^(\+62|62|0)8[1-9][0-9]{6,10}$)|(^\+?(\d[\d-. ]+)?(\([\d-. ]+\))?[\d-. ]+\d$)',
  );
  static final RegExp _hexColorRegex = RegExp(r'^#(?:[0-9a-fA-F]{3}){1,2}$');
  static final RegExp _rgbColorRegex = RegExp(
    r'^rgb\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*\)$',
  );
  static final RegExp _otpRegex = RegExp(r'^\d{4,8}$');
  static final RegExp _cryptoBtcRegex = RegExp(r'^[13][a-km-zA-HJ-NP-Z1-9]{25,34}$');
  static final RegExp _cryptoEthRegex = RegExp(r'^0x[a-fA-F0-9]{40}$');
  
  // Pre-compiled regex for code keywords to avoid recompilation in loop
  static final List<RegExp> _codeKeywordRegexes = [
    'function', 'class', 'import', 'void', 'const', 'var', 'let', 'final', 
    'public', 'private', 'protected', 'return', 'if', 'else', 'for', 'while'
  ].map((k) => RegExp(r'\b' + k + r'\b')).toList();

  static const List<String> _codeSymbols = ['{', '}', ';', '=>', '==', '!='];

  Future<void> dispose() async {
    await _entityExtractor.close();
  }

  /// Ensures the model is downloaded. Call this on app startup.
  Future<void> initialize() async {
     // Model downloading is handled by EntityExtractor internally or we skip
     // explicit management if EntityModelManager is not available in this version.
     // For now, we assume the English model is default or auto-managed.
  }

  // Secrets that are sensitive wherever they appear in a clip (e.g. inside an
  // `export TOKEN=...` line or a URL query string).
  static final List<RegExp> _secretRegexes = [
    RegExp(r'-----BEGIN [A-Z0-9 ]*PRIVATE KEY( BLOCK)?-----'), // PEM, OpenSSH, PGP
    RegExp(r'\b(?:AKIA|ASIA)[0-9A-Z]{16}\b'), // AWS access key id
    RegExp(r'\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{22,})'), // GitHub
    RegExp(r'\b[sr]k_(?:live|test)_[A-Za-z0-9]{16,}'), // Stripe secret/restricted
    RegExp(r'\bAIza[0-9A-Za-z_-]{35}'), // Google API key
    RegExp(r'\bxox[abprs]-[A-Za-z0-9-]{10,}'), // Slack
    RegExp(r'\bsk-[A-Za-z0-9_-]{20,}'), // OpenAI / Anthropic style
    RegExp(r'\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]*'), // JWT
    // URL with a password in it: scheme://user:password@host
    RegExp(r'\b[a-z][a-z0-9+.-]*://[^/\s:@]+:[^/\s@]+@', caseSensitive: false),
  ];

  // Single opaque tokens that are clearly something else, not a secret.
  static final List<RegExp> _notSecretTokenRegexes = [
    RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://'), // URL with scheme
    RegExp(r'^www\.', caseSensitive: false),
    RegExp(r'^[^@\s:]+@[^@\s]+\.[A-Za-z]{2,}$'), // email (a ':' before @ is user:password)
    RegExp(r'^([a-z0-9-]+\.)+[a-z]{2,}(/\S*)?$', caseSensitive: false), // domain
    RegExp(r'^(~|\.{1,2})?/|^[A-Za-z]:\\'), // file path
    RegExp(r'^#[0-9a-fA-F]{3,8}$'), // hex colour
    RegExp(r'^\+?[\d\s().-]+$'), // phone or number
    RegExp(r'^[A-Za-z]+[.,!?;:]*$'), // plain word
  ];

  // Shannon entropy (bits/char) above which a 20+ char letter+digit token is
  // treated as random. Random hex of 24+ chars stays above it (1st percentile
  // ~3.07), while repetitive strings like `abc123abc123...` fall below.
  static const double _entropyThreshold = 3.0;

  /// Whether [content] looks like a secret: a known key/token format, a
  /// password-like token, or a high-entropy token. Pattern based, so it
  /// cannot recognise every secret.
  static bool looksSecret(String content) {
    final trimmed = content.trim();
    if (_secretRegexes.any((r) => r.hasMatch(trimmed))) return true;

    // The rest only applies to a single opaque token.
    if (trimmed.length < 8 || RegExp(r'\s').hasMatch(trimmed)) return false;
    if (_notSecretTokenRegexes.any((r) => r.hasMatch(trimmed))) return false;

    final hasLower = trimmed.contains(RegExp(r'[a-z]'));
    final hasUpper = trimmed.contains(RegExp(r'[A-Z]'));
    final hasDigit = trimmed.contains(RegExp(r'[0-9]'));
    final hasSymbol = trimmed.contains(RegExp(r'[^A-Za-z0-9]'));
    final classes = [hasLower, hasUpper, hasDigit, hasSymbol].where((c) => c).length;
    if (trimmed.length <= 128 && classes >= 3) return true; // password-like

    return trimmed.length >= 20 &&
        (hasLower || hasUpper) &&
        hasDigit &&
        _shannonEntropy(trimmed) >= _entropyThreshold;
  }

  static double _shannonEntropy(String s) {
    final counts = <int, int>{};
    for (final c in s.codeUnits) {
      counts[c] = (counts[c] ?? 0) + 1;
    }
    return counts.values.fold(0.0, (sum, n) {
      final p = n / s.length;
      return sum - p * math.log(p) / math.ln2;
    });
  }

  Future<ClassificationResult> classify(String content) async {
    final result = await _classifyType(content.trim());
    // Crypto addresses are public by design; everything else gets the secret check.
    if (result.isSensitive || result.type == ClipType.crypto || !looksSecret(content)) {
      return result;
    }
    return ClassificationResult(
      type: result.type,
      isSensitive: true,
      confidenceScore: result.confidenceScore,
      entities: result.entities,
    );
  }

  Future<ClassificationResult> _classifyType(String trimmed) async {

    // 1. Check Custom Regex first (Fastest)
    if (_hexColorRegex.hasMatch(trimmed) || _rgbColorRegex.hasMatch(trimmed)) {
      return const ClassificationResult(type: ClipType.color);
    }

    if (_otpRegex.hasMatch(trimmed)) {
      return const ClassificationResult(type: ClipType.otp, isSensitive: true);
    }

    if (_cryptoBtcRegex.hasMatch(trimmed) || _cryptoEthRegex.hasMatch(trimmed)) {
      return const ClassificationResult(type: ClipType.crypto, isSensitive: false); // Addresses are public usually
    }

    // 2. Check Code Heuristics
    if (_isCode(trimmed)) {
      return const ClassificationResult(type: ClipType.code);
    }

    // 3. Use ML Kit Entity Extraction
    try {
      final List<EntityAnnotation> annotations = await _entityExtractor.annotateText(trimmed);
      final List<ExtractedEntityData> extractedEntities = [];

      for (final annotation in annotations) {
        for (final entity in annotation.entities) {
          extractedEntities.add(ExtractedEntityData(
            content: trimmed.substring(annotation.start, annotation.end),
            type: entity.type.name,
            start: annotation.start,
            end: annotation.end,
          ));
        }
      }
      
      if (annotations.isNotEmpty) {
        // Prioritize the entity that covers most of the string (dominant entity)
        // We require the entity to cover a significant portion of the text (> 80%) 
        // to classify the *entire* clip as that type.
        
        ClipType bestType = ClipType.text;
        double maxCoverage = 0.0;
        final int textLength = trimmed.length;

        for (final annotation in annotations) {
           final double coverage = (annotation.end - annotation.start) / textLength;
           
           for (final entity in annotation.entities) {
             ClipType? potentialType;
             switch (entity.type) {
               case EntityType.url:
                 potentialType = ClipType.url;
                 break;
               case EntityType.email:
                 potentialType = ClipType.email;
                 break;
               case EntityType.phone:
                 potentialType = ClipType.phone;
                 break;
               case EntityType.address:
                 potentialType = ClipType.address;
                 break;
               case EntityType.dateTime:
                 potentialType = ClipType.dateTime;
                 break;
               case EntityType.flightNumber:
                 potentialType = ClipType.flightNumber;
                 break;
               case EntityType.iban:
               case EntityType.paymentCard:
                 potentialType = ClipType.payment;
                 break;
               default:
                 potentialType = null;
             }
             
             if (potentialType != null) {
               // Only consider it a "Type" if it dominates the content
               if (coverage > 0.8) {
                  if (coverage > maxCoverage) {
                    maxCoverage = coverage;
                    bestType = potentialType;
                  }
               }
             }
           }
        }
        
        if (bestType != ClipType.text) {
             return ClassificationResult(
               type: bestType, 
               entities: extractedEntities,
               isSensitive: bestType == ClipType.payment,
             );
        }
        
        // Return with text type but with entities (e.g. text containing a date)
        if (extractedEntities.isNotEmpty) {
             return ClassificationResult(type: ClipType.text, entities: extractedEntities);
        }
      }
    } catch (e) {
      // Fallback
      // print('ML Kit Error: $e');
    }

    // 4. Fallback Regex for basic types if ML Kit fails or model not downloaded
    if (_emailRegex.hasMatch(trimmed)) return const ClassificationResult(type: ClipType.email);
    if (_urlRegex.hasMatch(trimmed)) return const ClassificationResult(type: ClipType.url);
    if (_phoneRegex.hasMatch(trimmed)) return const ClassificationResult(type: ClipType.phone);

    return const ClassificationResult(type: ClipType.text);
  }

  bool _isCode(String content) {
    if (content.length < 20) return false; // Too short to be meaningful code likely
    
    int score = 0;
    
    for (final regex in _codeKeywordRegexes) {
      if (regex.hasMatch(content)) score++;
    }
    
    for (final symbol in _codeSymbols) {
      if (content.contains(symbol)) score++;
    }

    return score >= 3; // Heuristic threshold
  }
}
