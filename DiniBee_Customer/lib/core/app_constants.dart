import '../data/models.dart';

abstract final class AppConstants {
  static const cuisines = <CuisineChoice>[
    CuisineChoice(
      name: 'Italian',
      image: 'assets/images/Chinese/cuisine_italian.png',
    ),
    CuisineChoice(
      name: 'Indian',
      image: 'assets/images/Chinese/cuisine_indian.png',
    ),
    CuisineChoice(
      name: 'Japanese',
      image: 'assets/images/Chinese/cuisine_japanese.png',
    ),
    CuisineChoice(
      name: 'Chinese',
      image: 'assets/images/Chinese/cuisine_chinese.png',
    ),
    CuisineChoice(
      name: 'Mexican',
      image: 'assets/images/Chinese/cuisine_mexican.png',
    ),
    CuisineChoice(
      name: 'Thai',
      image: 'assets/images/Chinese/cuisine_thai.png',
    ),
    CuisineChoice(
      name: 'Seafood',
      image: 'assets/images/Chinese/cuisine_seafood.png',
    ),
    CuisineChoice(
      name: 'Continental',
      image: 'assets/images/Chinese/cuisine_continental.png',
    ),
    CuisineChoice(
      name: 'Healthy',
      image: 'assets/images/Chinese/cuisine_healthy.png',
    ),
  ];
}
