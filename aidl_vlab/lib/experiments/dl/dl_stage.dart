import '../../data/models.dart';
import 'dl_3_optimizers_and_learning_rate_comparison.dart';
import 'dl_4_overfitting_and_regularization.dart';
import 'dl_5_cnn_feature_map_visualization.dart';
import 'dl_6_attention_mechanism_visualizer.dart';
import 'dl_7_cnn_image_classification.dart';
import 'dl_8_inception_resnet_feature_visualization.dart';
import 'dl_9_transformer_attention_mechanism_visualizer.dart';

/// Deep Learning stage — aligned 1:1 to website `DL-1`..`DL-7`.
const List<Experiment> dlExperiments = [
  dl3Experiment, // DL-1: Optimizers and Learning Rate Comparison (web dl3)
  dl4Experiment, // DL-2: Overfitting and Regularization (web dl4)
  dl5Experiment, // DL-3: Autoencoders (web dl5)
  dl6Experiment, // DL-4: CNN Feature Map Visualization (web dl6)
  dl7Experiment, // DL-5: CNN Image Classification (web dl7)
  dl8Experiment, // DL-6: Inception-ResNet Feature Visualization (web dl8)
  dl9Experiment, // DL-7: Attention Mechanism Visualizer (web dl9)
];
