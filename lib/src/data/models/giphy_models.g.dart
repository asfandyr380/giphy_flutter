// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'giphy_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GiphyGifModel _$GiphyGifModelFromJson(Map<String, dynamic> json) =>
    GiphyGifModel(
      id: json['id'] as String,
      title: json['title'] as String,
      url: json['url'] as String?,
      images: GiphyImagesModel.fromJson(json['images'] as Map<String, dynamic>),
      rating: json['rating'] as String?,
    );

Map<String, dynamic> _$GiphyGifModelToJson(GiphyGifModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'url': instance.url,
      'rating': instance.rating,
      'images': instance.images,
    };

GiphyImagesModel _$GiphyImagesModelFromJson(Map<String, dynamic> json) =>
    GiphyImagesModel(
      original: GiphyImageModel.fromJson(
        json['original'] as Map<String, dynamic>,
      ),
      fixedHeight: GiphyImageModel.fromJson(
        json['fixed_height'] as Map<String, dynamic>,
      ),
      preview: GiphyImageModel.fromJson(
        json['preview_gif'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$GiphyImagesModelToJson(GiphyImagesModel instance) =>
    <String, dynamic>{
      'original': instance.original,
      'fixed_height': instance.fixedHeight,
      'preview_gif': instance.preview,
    };

GiphyImageModel _$GiphyImageModelFromJson(Map<String, dynamic> json) =>
    GiphyImageModel(
      url: json['url'] as String,
      width: json['width'] as String?,
      height: json['height'] as String?,
      size: json['size'] as String?,
    );

Map<String, dynamic> _$GiphyImageModelToJson(GiphyImageModel instance) =>
    <String, dynamic>{
      'url': instance.url,
      'width': instance.width,
      'height': instance.height,
      'size': instance.size,
    };

GiphyPaginationModel _$GiphyPaginationModelFromJson(
  Map<String, dynamic> json,
) => GiphyPaginationModel(
  totalCount: (json['total_count'] as num).toInt(),
  count: (json['count'] as num).toInt(),
  offset: (json['offset'] as num).toInt(),
);

Map<String, dynamic> _$GiphyPaginationModelToJson(
  GiphyPaginationModel instance,
) => <String, dynamic>{
  'total_count': instance.totalCount,
  'count': instance.count,
  'offset': instance.offset,
};

GiphyResponse<T> _$GiphyResponseFromJson<T>(
  Map<String, dynamic> json,
  T Function(Object? json) fromJsonT,
) => GiphyResponse<T>(
  data: fromJsonT(json['data']),
  pagination: json['pagination'] == null
      ? null
      : GiphyPaginationModel.fromJson(
          json['pagination'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$GiphyResponseToJson<T>(
  GiphyResponse<T> instance,
  Object? Function(T value) toJsonT,
) => <String, dynamic>{
  'data': toJsonT(instance.data),
  'pagination': instance.pagination,
};
