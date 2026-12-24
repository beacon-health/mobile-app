/// Every mark that gets typed or stored as an apostrophe. iPhone keyboards
/// type the curly one (’), and most listings hold the straight one (').
final RegExp _apostrophes = RegExp("['‘’ʼ`´]");

/// [text] as search compares it: lower case, with one kind of apostrophe.
/// Use it on both sides of a comparison.
String searchKey(String text) =>
    text.toLowerCase().replaceAll(_apostrophes, "'");

/// The spellings of [query] to ask the server for. It matches characters
/// exactly, and listings hold both kinds of apostrophe.
List<String> searchSpellings(String query) => {
      query.replaceAll(_apostrophes, "'"),
      query.replaceAll(_apostrophes, '’'),
    }.toList();
