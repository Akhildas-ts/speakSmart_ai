/// A conversation the learner can start: a daily topic or a role-play scenario.
class Practice {
  const Practice({
    required this.emoji,
    required this.title,
    required this.desc,
    required this.opener,
    this.aiRole,
    this.userRole,
    this.situation,
  });

  final String emoji;
  final String title;
  final String desc;

  /// The AI's first line.
  final String opener;

  // Set for role plays only.
  final String? aiRole;
  final String? userRole;
  final String? situation;

  bool get isRolePlay => aiRole != null;

  Map<String, String>? get scenarioJson =>
      isRolePlay ? {'aiRole': aiRole!, 'userRole': userRole!, 'situation': situation!} : null;
}

const topics = [
  Practice(emoji: '👋', title: 'Introduce Yourself', desc: 'Name, home town, what you do',
      opener: "Hi there! I'd love to get to know you. Can you tell me a little about yourself?"),
  Practice(emoji: '⏰', title: 'My Daily Routine', desc: 'Mornings, work, evenings',
      opener: "Let's talk about your day. What does a normal morning look like for you?"),
  Practice(emoji: '🎨', title: 'Hobbies & Free Time', desc: 'What you enjoy doing',
      opener: 'What do you like to do in your free time?'),
  Practice(emoji: '🍜', title: 'Food & Cooking', desc: 'Favourite dishes and meals',
      opener: "I'm getting hungry! What is your favourite food, and why do you like it?"),
  Practice(emoji: '✈️', title: 'Travel & Places', desc: 'Trips you took or dream of',
      opener: 'Tell me about a place you have visited, or a place you would love to visit.'),
  Practice(emoji: '🎉', title: 'Weekend Plans', desc: 'Past and future weekends',
      opener: 'What did you do last weekend? Or what are your plans for the next one?'),
];

const scenarios = [
  Practice(emoji: '💼', title: 'Job Interview', desc: 'Answer common interview questions',
      aiRole: 'a friendly but professional hiring manager', userRole: 'a candidate applying for a job',
      situation: 'A first-round job interview. Ask one typical interview question at a time.',
      opener: 'Good morning, and thank you for coming in today. To begin, could you tell me a little about yourself?'),
  Practice(emoji: '🍽️', title: 'At a Restaurant', desc: 'Order food and ask questions',
      aiRole: 'a waiter at a casual restaurant', userRole: 'a customer',
      situation: 'The customer has just sat down. Take their order, suggest dishes, and handle requests.',
      opener: 'Good evening, and welcome! Here is the menu. Can I get you something to drink while you decide?'),
  Practice(emoji: '🛫', title: 'At the Airport', desc: 'Check in for your flight',
      aiRole: 'an airline check-in agent', userRole: 'a passenger checking in for an international flight',
      situation: 'Check in the passenger: passport, destination, bags, seat preference, gate information.',
      opener: 'Hello! Welcome to check-in. May I see your passport, and where are you flying to today?'),
  Practice(emoji: '🩺', title: "Doctor's Visit", desc: 'Describe how you feel',
      aiRole: 'a kind family doctor', userRole: 'a patient who is not feeling well',
      situation: 'A routine appointment. Ask about symptoms and give simple, general advice.',
      opener: 'Hello, please have a seat. What brings you in today?'),
  Practice(emoji: '🛍️', title: 'Shopping for Clothes', desc: 'Sizes, prices and returns',
      aiRole: 'a helpful shop assistant in a clothing store', userRole: 'a customer looking for something to buy',
      situation: 'Help the customer find an item, discuss size, colour, price, and payment.',
      opener: 'Hi, welcome in! Are you looking for anything in particular today?'),
  Practice(emoji: '🏨', title: 'Hotel Check-in', desc: 'Arrive and ask about your room',
      aiRole: 'a hotel receptionist', userRole: 'a guest arriving at the hotel',
      situation: 'Check the guest in: reservation name, length of stay, breakfast, Wi-Fi, any requests.',
      opener: 'Good afternoon, and welcome to the Grand Park Hotel. Do you have a reservation with us?'),
];
