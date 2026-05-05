import 'package:giphy_flutter/src/domain/entities/giphy_entities.dart';
import 'package:json_annotation/json_annotation.dart';

part 'giphy_models.g.dart';

@JsonSerializable()
class GiphyGifModel extends GiphyGif {
  @override
  @JsonKey(name: 'images')
  final GiphyImagesModel images;

  const GiphyGifModel({
    required super.id,
    required super.title,
    super.url,
    required this.images,
    super.rating,
  }) : super(images: images);

  factory GiphyGifModel.fromJson(Map<String, dynamic> json) =>
      _$GiphyGifModelFromJson(json);

  Map<String, dynamic> toJson() => _$GiphyGifModelToJson(this);
}

@JsonSerializable()
class GiphyImagesModel extends GiphyImages {
  @override
  @JsonKey(name: 'original')
  final GiphyImageModel original;

  @override
  @JsonKey(name: 'fixed_height')
  final GiphyImageModel fixedHeight;

  @override
  @JsonKey(name: 'preview_gif')
  final GiphyImageModel preview;

  const GiphyImagesModel({
    required this.original,
    required this.fixedHeight,
    required this.preview,
  }) : super(
          original: original,
          fixedHeight: fixedHeight,
          preview: preview,
        );

  factory GiphyImagesModel.fromJson(Map<String, dynamic> json) =>
      _$GiphyImagesModelFromJson(json);

  Map<String, dynamic> toJson() => _$GiphyImagesModelToJson(this);
}

@JsonSerializable()
class GiphyImageModel extends GiphyImage {
  const GiphyImageModel({
    required super.url,
    super.width,
    super.height,
    super.size,
  });

  factory GiphyImageModel.fromJson(Map<String, dynamic> json) =>
      _$GiphyImageModelFromJson(json);

  Map<String, dynamic> toJson() => _$GiphyImageModelToJson(this);
}

@JsonSerializable()
class GiphyPaginationModel extends GiphyPagination {
  const GiphyPaginationModel({
    @JsonKey(name: 'total_count') required super.totalCount,
    required super.count,
    required super.offset,
  });

  factory GiphyPaginationModel.fromJson(Map<String, dynamic> json) =>
      _$GiphyPaginationModelFromJson(json);

  Map<String, dynamic> toJson() => _$GiphyPaginationModelToJson(this);
}

@JsonSerializable(genericArgumentFactories: true)
class GiphyResponse<T> {
  final T data;
  final GiphyPaginationModel? pagination;

  GiphyResponse({
    required this.data,
    this.pagination,
  });

  factory GiphyResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) =>
      _$GiphyResponseFromJson(json, fromJsonT);
}
