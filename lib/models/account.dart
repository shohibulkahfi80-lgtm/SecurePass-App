class Account {
  int? id;
  String title;     
  String username;  
  Account({this.id, required this.title, required this.username});


  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'username': username,
    };
  }

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'],
      title: map['title'],
      username: map['username'],
    );
  }
}