import '../repositories/favorites_repository.dart';

/// Application service for favorite ids.
///
/// Riverpod state -> FavoritesService -> FavoritesRepository -> storage.
/// The controller owns in-memory state; the service owns the persistence
/// operation; the repository hides where favorites are stored.
class FavoritesService {
  const FavoritesService({required this.repository});

  final FavoritesRepository repository;

  Future<Set<String>> loadFavoriteIds() => repository.loadFavoriteIds();

  Future<void> saveFavoriteIds(Set<String> favoriteIds) =>
      repository.saveFavoriteIds(favoriteIds);
}
