import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_json.dart';
import '../../../../core/network/api_names.dart';
import '../../../../core/session/session.dart';
import '../../store_setup/data/api_designer_store.dart';
import '../domain/content_models.dart';
import 'mock_content_repository.dart';

/// The designer's posts and reels against `/api/designer/store/posts`.
/// On the server a post has 1–5 images **or** one video, so a reel is a
/// post with a video (`POST /videos`, field `videos`, MP4 / WebM, 10 MB).
///
/// The editor's choices ([loadEditorOptions]) come from the designer's own
/// store: its address / city as the location, its collections to tag.
///
/// Not on the server yet, so still from the mock: pinning, audience,
/// tagged collections being saved, and a reel's cover picture.
class ApiContentRepository extends MockContentRepository {
  ApiContentRepository(this._store);

  final ApiDesignerStore _store;

  static const _path = '${ApiDesignerStore.base}/posts';

  ApiClient get _api => _store.api;

  /// Never the sample store: without it Create Post / Create Reel could not
  /// open in production. If the store cannot be read, the editor still
  /// opens with no location or collection choices.
  @override
  Future<EditorOptions> loadEditorOptions() async {
    try {
      return editorOptionsFromStore(await _store.load());
    } catch (_) {
      return EditorOptions(
        locations: [if (Session.city.trim().isNotEmpty) Session.city.trim()],
        products: const [],
      );
    }
  }

  /// Locations and taggable collections from `GET /api/designer/store`
  /// (public for tests).
  static EditorOptions editorOptionsFromStore(ApiMap store) {
    final info = store.unwrap('basicInfo');
    final places = <String>{
      for (final key in const ['studioAddress', 'address', 'area', 'city'])
        if (info.str([key]).trim() case final v when v.isNotEmpty) v,
      if (Session.city.trim().isNotEmpty) Session.city.trim(),
    };
    return EditorOptions(
      locations: places.toList(),
      products: [
        for (final c in store.list(ApiNames.listKeys))
          if (c.str(['title', 'name']).trim() case final title
              when title.isNotEmpty)
            TaggableProduct(id: c.str(ApiNames.idKeys), title: title),
      ],
    );
  }

  @override
  Future<PostDraft> loadPost(String postId) async {
    final m = await _load(postId);
    final images = [
      for (final i in m.list(['images'])) imageOf(i).url,
    ];
    return PostDraft(
      media: [for (final u in images) RemoteMedia(u)],
      caption: m.str(['caption']),
      hashtags: _tags(m),
      location: m.strOrNull(['location']),
    );
  }

  @override
  Future<String> createPost(PostDraft draft) async {
    final ids = await _store.imageIds('$_path/images', _coverFirst(draft));
    final json = await _api.post(
      _path,
      body: {
        ..._text(draft.caption, draft.hashtags, draft.location),
        'imageIds': ids,
      },
    );
    return _idOf(json);
  }

  @override
  Future<void> updatePost(String postId, PostDraft draft) async {
    final ids = await _store.imageIds('$_path/images', _coverFirst(draft));
    await _call(
      postId,
      () => _api.put(
        '$_path/$postId',
        body: {
          ..._text(draft.caption, draft.hashtags, draft.location),
          'imageIds': ids,
        },
      ),
    );
  }

  @override
  Future<void> deletePost(String postId) =>
      _call(postId, () => _api.delete('$_path/$postId'));

  @override
  Future<List<ContentSummary>> loadMyReels() async {
    final json = await _api.get(_path, query: const {'limit': '50'});
    final posts = json is List
        ? [for (final p in json) ApiMap(p as Map<String, dynamic>)]
        : ApiMap(json as Map<String, dynamic>).list(['posts', 'items', 'data']);
    return [
      for (final p in posts)
        if (p.list(['videos']).isNotEmpty)
          ContentSummary(
            id: p.str(['id', 'postId']),
            title: p.str(['caption']),
            coverUrl: null,
            createdAt: p.date(['createdAt']) ?? DateTime.now(),
          ),
    ];
  }

  @override
  Future<ReelDraft> loadReel(String reelId) async {
    final m = await _load(reelId);
    final video = m.list(['videos']).firstOrNull;
    return ReelDraft(
      videoUrl: video?.str(['url', 'videoUrl']),
      caption: m.str(['caption']),
      hashtags: _tags(m),
      location: m.strOrNull(['location']),
    );
  }

  @override
  Future<String> createReel(ReelDraft draft) async {
    final json = await _api.post(
      _path,
      body: {
        ..._text(draft.caption, draft.hashtags, draft.location),
        'videoIds': [await _video(draft)],
      },
    );
    return _idOf(json);
  }

  @override
  Future<void> updateReel(String reelId, ReelDraft draft) async {
    final videoIds = draft.video == null
        ? [imageIdFromUrl(draft.videoUrl ?? '')]
        : [await _video(draft)];
    await _call(
      reelId,
      () => _api.put(
        '$_path/$reelId',
        body: {
          ..._text(draft.caption, draft.hashtags, draft.location),
          'videoIds': videoIds,
        },
      ),
    );
  }

  @override
  Future<void> deleteReel(String reelId) =>
      _call(reelId, () => _api.delete('$_path/$reelId'));

  Future<String> _video(ReelDraft draft) async {
    final v = draft.video!;
    final json = await _api.upload('$_path/videos', 'videos', [
      UploadFile.path(v.name, v.path),
    ]);
    final m = ApiMap(json as Map<String, dynamic>);
    final video = m.list(['videos']).firstOrNull ?? m.unwrap('video');
    return video.str(['videoId', 'id']);
  }

  Future<ApiMap> _load(String id) async {
    final json = await _call(id, () => _api.get('$_path/$id'));
    return ApiMap(json as Map<String, dynamic>).unwrap('post');
  }

  /// The server has no cover setting: the cover goes first.
  static List<DraftMedia> _coverFirst(PostDraft d) {
    final media = List.of(d.media);
    if (d.coverIndex > 0 && d.coverIndex < media.length) {
      media.insert(0, media.removeAt(d.coverIndex));
    }
    return media;
  }

  static Map<String, dynamic> _text(
    String caption,
    List<String> hashtags,
    String? location,
  ) => {
    'caption': caption,
    'hashtags': hashtags,
    if ((location ?? '').trim().isNotEmpty) 'location': location!.trim(),
  };

  static List<String> _tags(ApiMap m) => [
    for (final t in (m.any(['hashtags']) as List?) ?? const []) '$t',
  ];

  static String _idOf(Object? json) => json is Map<String, dynamic>
      ? ApiMap(json).unwrap('post').str(['id', 'postId'])
      : '';

  static Future<T> _call<T>(String id, Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.status == 404) throw ContentNotFoundException(id);
      rethrow;
    }
  }
}
