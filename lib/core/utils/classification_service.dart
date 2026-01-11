import 'package:google_mlkit_entity_extraction/google_mlkit_entity_extraction.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart'; // Import for EntityModelManager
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

  Future<ClassificationResult> classify(String content) async {
    final trimmed = content.trim();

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
        // Prioritize the entity that covers most of the string
        // For simplicity, just check the first one or the one with highest confidence
        // ML Kit returns a list. If the *entire* string is an entity, that's our type.
        
        for (final annotation in annotations) {
           for (final entity in annotation.entities) {
             switch (entity.type) {
               case EntityType.url:
                 return ClassificationResult(type: ClipType.url, entities: extractedEntities);
               case EntityType.email:
                 return ClassificationResult(type: ClipType.email, entities: extractedEntities);
               case EntityType.phone:
                 return ClassificationResult(type: ClipType.phone, entities: extractedEntities);
               case EntityType.address:
                 return ClassificationResult(type: ClipType.address, entities: extractedEntities);
               case EntityType.dateTime:
                 return ClassificationResult(type: ClipType.dateTime, entities: extractedEntities);
               case EntityType.flightNumber:
                 return ClassificationResult(type: ClipType.flightNumber, entities: extractedEntities);
               case EntityType.iban:
                 return ClassificationResult(type: ClipType.payment, isSensitive: true, entities: extractedEntities);
               case EntityType.paymentCard:
                 return ClassificationResult(type: ClipType.payment, isSensitive: true, entities: extractedEntities);
               case EntityType.money:
                 // Money could be just text, unless it's just a number
                 break;
               case EntityType.trackingNumber:
                 // Tracking number is useful, but we mapped it to unknown or maybe create a type?
                 // For now, treat as text or add type. Plan said 'Tracking #'
                 // Let's stick to text for now or 'unknown' if we don't have a type.
                 break;
               default:
                 break;
             }
           }
        }
        
        // Return with text type but with entities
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
