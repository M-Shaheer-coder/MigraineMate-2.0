import 'records.dart';

enum Destination { local, ai, web, studies }

class RequestPlan {
  const RequestPlan(this.destination, this.query, {this.review = false});
  final Destination destination;
  final String query;
  // Even with automatic permission, review potentially identifying text.
  final bool review;
}

RequestPlan routeRequest(String message, {bool hasSelection = false}) {
  final text = message
      .trim()
      .replaceFirst(RegExp(r'^hey [^ ,]+[, ]+', caseSensitive: false), '')
      .trim();
  final q = normalize(text);
  bool matches(String pattern) => RegExp(pattern).hasMatch(q);
  final privateText = matches(
      r"\b(i|i'm|my|mine|meri|mera|mere|mujhe|patient|email|phone|address|dob|diagnosed|prescribed)\b|@|\d{6,}|\d+\s*/\s*10|[\u0600-\u06ff]");
  final personal = matches(
      r'\b(diary|logs?|logged|records?|check.ins?|entries|entry|my data|my history|my symptoms|my triggers|my steps|my medications?|my migraines?|my episodes?|my insights|my reports?)\b');
  final dates = matches(
      r'\b(last|this|past|previous) (?:\d+ )?(?:days?|weeks?|months?|years?|episodes?|migraines?)\b|\b(today|yesterday|latest episode|latest migraine|worst|compare months)\b');
  final follow = hasSelection &&
      matches(
          r'\b(those|them|these|their|were severe|of them|replay|export)\b');
  final command = matches(
      r'^(?:open|launch|go to|take me|set hue|change hue|log|record|export|replay|start|turn on|turn off|enable|disable|stop)\b|\b(theme studio|comfort mode|quiet mode|attack mode|new entry|my pain is|i have a migraine|change.*theme|make everything|timer|reduce brightness|dim screen)\b');
  final local = RequestPlan(Destination.local, text);
  if (command ||
      personal ||
      follow ||
      matches(
          r'\b(my|meri|mera|mere) (?:last |worst |latest )?(?:sleep|water|stress|hydration|history|pain|medicines|check.ins|headaches?)\b'))
    return local;
  final explicit = RegExp(
          r'^(?:please )?(research|find studies|show studies|find papers|studies|search(?: the web)?|look up|web search|web|ask ai|online ai)[: ,]+',
          caseSensitive: false)
      .firstMatch(text);
  if (explicit != null) {
    final verb = explicit[1]!.toLowerCase();
    final target =
        verb.contains('stud') || verb.contains('papers') || verb == 'research'
            ? Destination.studies
            : verb.contains('ai')
                ? Destination.ai
                : Destination.web;
    return RequestPlan(target, text.substring(explicit.end).trim(),
        review: privateText);
  }
  if (dates ||
      matches(r'\b(steps?|pedometer|water intake|hydration|stress level|sleep hours|severe episodes|average severity|highest severity|pdf|replay|my last|my average|my pain|my sleep|my water)\b|کتنے|اس ماہ|پچھلے مہینے') &&
          !matches(r'^(what is|what are|why does|how does|can |does )'))
    return local;
  if (matches(
      r'\b(studies|clinical trials|research papers|scientific evidence|published research)\b'))
    return RequestPlan(Destination.studies, text, review: privateText);
  if (matches(
      r'\b(websites|online sources|search the web|web links|latest news)\b'))
    return RequestPlan(Destination.web, text, review: privateText);
  final generalQuestion = matches(
          r'^(what|why|does|do |is |are |how|can |could |should |explain|tell me|give me|who |when |which |where |describe|help |tips |please explain)') ||
      q.endsWith('?');
  if (matches(
          r'\b(episodes?|migraines?|triggers?|symptoms?|severity|duration|insights|headache|stress|sleep|nausea|pain|dard|medications?|water)\b') &&
      (matches(
              r'\b(my|mine|meri|mera|mere|mujhe|i had|i have|show my|compare|last|above|below|over|under)\b') ||
          !generalQuestion &&
              matches(
                  r'\b(episodes?|severity|triggers|insights|pain level|medications?|duration)\b')))
    return local;
  if (matches(
      r'^(calendar|weather|diary|insights|profile|settings|zen|reports|medications?|emergency|hydration|my check.ins|compare months)$|theme|animation speed|darken screen|buttons|hurts|nauseous'))
    return local;
  return RequestPlan(Destination.ai, text, review: privateText);
}
