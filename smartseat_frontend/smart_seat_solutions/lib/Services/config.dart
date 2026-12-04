class ApiConstants {
         // static const String baseUrl = 'http://13.203.253.8:8080';
     //  static const String baseUrl = 'http://172.25.10.134:8080';  ///Bhushan server
        static const String baseUrl = 'http://172.25.10.167:7000';   ///Akanksha Server
   // static const String baseUrl = 'http://13.203.40.2:7000';    ///Mokshada Server

  static const String login = '$baseUrl/auth/login';
  static const String getUserById = '$baseUrl/users/getuser/';
  static const String addUser = '$baseUrl/auth/register';


  static const String getPersonalizationData = '$baseUrl/seatpersonalization/user/';
  static const String  getStrokeCount = '$baseUrl/strokes/';


  static const String  getComfortIndex = '$baseUrl/comfort/current/';




}