import 'package:flutter/material.dart';

import 'autoencoder_sim.dart';
import 'backprop_sim.dart';
import 'cnn_sim.dart';
import 'inception_sim.dart';
import 'kmeans_sim.dart';
import 'knn_sim.dart';
import 'linear_regression_sim.dart';
import 'logistic_regression_sim.dart';
import 'ocr_sim.dart';
import 'posenet_sim.dart';
import 'random_forest_sim.dart';
import 'svm_sim.dart';
import 'yolo_sim.dart';

Widget buildSimulation(String slug) => switch (slug) {
  'linear-regression' => const LinearRegressionSim(),
  'logistic-regression' => const LogisticRegressionSim(),
  'knn' => const KnnSim(),
  'svm' => const SvmSim(),
  'random-forest' => const RandomForestSim(),
  'kmeans' => const KMeansSim(),
  'autoencoders' => const AutoencoderSim(),
  'backpropagation' => const BackpropSim(),
  'cnn' => const CnnSim(),
  'inception-resnet' => const InceptionSim(),
  'ocr' => const OcrSim(),
  'yolo' => const YoloSim(),
  'posenet' => const PoseNetSim(),
  _ => const Center(child: Text('Simulation coming soon')),
};
