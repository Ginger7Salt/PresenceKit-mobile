import '../services/backend_client.dart';
import '../models/app_models.dart';

/// Owns activity requests; widgets receive this domain boundary.
class ActivityController {
  ActivityController(this.client);
  final BackendClient client;
  Future<ReadingLibraryBook> readingAddBook({
    required List<int> bytes,
    required String filename,
    required String token,
  }) => client.readingAddBook(bytes: bytes, filename: filename, token: token);
  Future<List<ReadingLibraryBook>> readingLibrary({required String token}) =>
      client.readingLibrary(token: token);
  Future<void> readingDeleteBook({
    required String bookId,
    required String token,
  }) => client.readingDeleteBook(bookId: bookId, token: token);
  Future<ReadingState> readingStartFromLibrary({
    required String bookId,
    required String token,
    int startPage = 1,
  }) => client.readingStartFromLibrary(
    bookId: bookId,
    token: token,
    startPage: startPage,
  );
  Future<ReadingState> readingState({required String token}) =>
      client.readingState(token: token);
  Future<ReadingPageResult> readingPage({
    required String sessionId,
    required int page,
    required String token,
  }) => client.readingPage(sessionId: sessionId, page: page, token: token);
  Future<ReadingPageResult> readingTurnPage({
    required String sessionId,
    required String direction,
    required String token,
  }) => client.readingTurnPage(
    sessionId: sessionId,
    direction: direction,
    token: token,
  );
  Future<void> readingClose({
    required String sessionId,
    required String token,
  }) => client.readingClose(sessionId: sessionId, token: token);
  Future<ActivityChatResult> readingChat({
    required String sessionId,
    required String message,
    required String token,
  }) =>
      client.readingChat(sessionId: sessionId, message: message, token: token);
  Future<GomokuState> gomokuStart({required String token}) =>
      client.gomokuStart(token: token);
  Future<GomokuState> gomokuState({required String token}) =>
      client.gomokuState(token: token);
  Future<GomokuState> gomokuMove({
    required String sessionId,
    required int x,
    required int y,
    required String token,
  }) => client.gomokuMove(sessionId: sessionId, x: x, y: y, token: token);
  Future<GomokuState> gomokuAiMove({
    required String sessionId,
    required String token,
  }) => client.gomokuAiMove(sessionId: sessionId, token: token);
  Future<void> gomokuClose({
    required String sessionId,
    required String token,
  }) => client.gomokuClose(sessionId: sessionId, token: token);
  Future<ActivityChatResult> gomokuChat({
    required String sessionId,
    required String message,
    required String token,
  }) => client.gomokuChat(sessionId: sessionId, message: message, token: token);
  Future<ChessState> chessStart({required String token}) =>
      client.chessStart(token: token);
  Future<ChessState> chessState({required String token}) =>
      client.chessState(token: token);
  Future<List<String>> chessLegalMoves({
    required String sessionId,
    required String token,
  }) => client.chessLegalMoves(sessionId: sessionId, token: token);
  Future<ChessState> chessMove({
    required String sessionId,
    required String uci,
    required String token,
  }) => client.chessMove(sessionId: sessionId, uci: uci, token: token);
  Future<ChessState> chessAiMove({
    required String sessionId,
    required String token,
  }) => client.chessAiMove(sessionId: sessionId, token: token);
  Future<void> chessClose({required String sessionId, required String token}) =>
      client.chessClose(sessionId: sessionId, token: token);
  Future<ActivityChatResult> chessChat({
    required String sessionId,
    required String message,
    required String token,
  }) => client.chessChat(sessionId: sessionId, message: message, token: token);
  Future<DreamSeedState> dreamSeedStart({required String token}) =>
      client.dreamSeedStart(token: token);
  Future<DreamSeedState> dreamSeedState({required String token}) =>
      client.dreamSeedState(token: token);
  Future<ActivityChatResult> dreamSeedChat({
    required String sessionId,
    required String message,
    required String token,
  }) => client.dreamSeedChat(
    sessionId: sessionId,
    message: message,
    token: token,
  );
  Future<void> dreamSeedClose({
    required String sessionId,
    required String token,
  }) => client.dreamSeedClose(sessionId: sessionId, token: token);
}
