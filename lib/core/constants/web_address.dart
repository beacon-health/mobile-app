/// Where the web version lives for good, ending in a slash, or null until it
/// has a permanent address.
///
/// Setting it turns links on wherever a facility is shared. Until then nothing
/// hands out a link, not even the web version itself: one to a trial address
/// would stop working later.
const Uri? publicWebAddress = null;
