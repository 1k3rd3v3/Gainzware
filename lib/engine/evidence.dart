/// Fuentes científicas que respaldan las reglas del motor.
///
/// Todas las citas viven aquí, en un solo lugar, para que cada regla las
/// referencie sin duplicarlas. `verified: false` significa que la cita no se
/// ha comprobado todavía contra la publicación original (PubMed / DOI).
library;

/// Qué tan fuerte es la evidencia detrás de una regla.
enum EvidenceLevel {
  metaAnalysis('Metaanálisis / revisión sistemática'),
  study('Estudio individual'),
  expertConsensus('Revisión narrativa o consenso de expertos'),
  coachingPractice('Práctica habitual de entrenadores'),
  engineAssumption('Suposición del motor (se corrige con tus datos)');

  const EvidenceLevel(this.label);
  final String label;
}

class Evidence {
  const Evidence(this.citation, this.level, {this.verified = true});

  final String citation;
  final EvidenceLevel level;
  final bool verified;
}

abstract final class Sources {
  static const epley1985 = Evidence(
    'Epley B. (1985). Poundage Chart. Boyd Epley Workout. Lincoln, NE.',
    EvidenceLevel.coachingPractice,
  );
  static const reynolds2006 = Evidence(
    'Reynolds JM, Gordon TJ, Robergs RA. (2006). Prediction of one repetition '
    'maximum strength from multiple repetition maximum testing and '
    'anthropometry. J Strength Cond Res 20(3):584-592.',
    EvidenceLevel.study,
  );
  static const zourdos2016 = Evidence(
    'Zourdos MC, et al. (2016). Novel resistance training-specific rating of '
    'perceived exertion scale measuring repetitions in reserve. '
    'J Strength Cond Res 30(1):267-275.',
    EvidenceLevel.study,
  );
  static const helms2016 = Evidence(
    'Helms ER, Cronin J, Storey A, Zourdos MC. (2016). Application of the '
    'repetitions in reserve-based rating of perceived exertion scale for '
    'resistance training. Strength Cond J 38(4):42-49.',
    EvidenceLevel.expertConsensus,
  );
  static const doubleProgression = Evidence(
    'Doble progresión: primero subir repeticiones dentro de un rango y, al '
    'llegar al tope, subir la carga.',
    EvidenceLevel.coachingPractice,
  );
  static const schoenfeld2017Volume = Evidence(
    'Schoenfeld BJ, Ogborn D, Krieger JW. (2017). Dose-response relationship '
    'between weekly resistance training volume and increases in muscle mass: '
    'a systematic review and meta-analysis. J Sports Sci 35(11):1073-1082.',
    EvidenceLevel.metaAnalysis,
  );
  static const bazValle2022 = Evidence(
    'Baz-Valle E, et al. (2022). A systematic review of the effects of '
    'different resistance training volumes on muscle hypertrophy. '
    'J Hum Kinet 81:199-210.',
    EvidenceLevel.metaAnalysis,
    verified: false,
  );
  static const pelland2024 = Evidence(
    'Pelland JC, et al. (2024). The resistance training dose-response: '
    'meta-regressions exploring the effects of weekly volume and frequency on '
    'muscle hypertrophy and strength gains. SportRxiv (preprint).',
    EvidenceLevel.metaAnalysis,
    verified: false,
  );
  static const refalo2023 = Evidence(
    'Refalo MC, Helms ER, Trexler ET, Hamilton DL, Fyfe JJ. (2023). Influence '
    'of resistance training proximity-to-failure on skeletal muscle '
    'hypertrophy: a systematic review with meta-analysis. '
    'Sports Med 53(3):649-665.',
    EvidenceLevel.metaAnalysis,
  );
  static const schoenfeld2021Loading = Evidence(
    'Schoenfeld BJ, Grgic J, Van Every DW, Plotkin DL. (2021). Loading '
    'recommendations for muscle strength, hypertrophy, and local endurance: '
    'a re-examination of the repetition continuum. Sports 9(2):32.',
    EvidenceLevel.expertConsensus,
  );
  static const iraki2019 = Evidence(
    'Iraki J, Fitschen P, Espinar S, Helms E. (2019). Nutrition '
    'recommendations for bodybuilders in the off-season: a narrative review. '
    'Sports 7(7):154.',
    EvidenceLevel.expertConsensus,
  );
  static const morton2018 = Evidence(
    'Morton RW, et al. (2018). A systematic review, meta-analysis and '
    'meta-regression of the effect of protein supplementation on resistance '
    'training-induced gains in muscle mass and strength in healthy adults. '
    'Br J Sports Med 52(6):376-384.',
    EvidenceLevel.metaAnalysis,
  );
  static const mifflin1990 = Evidence(
    'Mifflin MD, St Jeor ST, et al. (1990). A new predictive equation for '
    'resting energy expenditure in healthy individuals. '
    'Am J Clin Nutr 51(2):241-247.',
    EvidenceLevel.study,
  );
  static const hall2008 = Evidence(
    'Hall KD. (2008). What is the required energy deficit per unit weight '
    'loss? Int J Obes 32(3):573-576.',
    EvidenceLevel.study,
  );
  static const weightTrendSmoothing = Evidence(
    'Media móvil exponencial del peso diario con suavizado del 10 % '
    '(método popularizado por J. Walker, "The Hacker\'s Diet").',
    EvidenceLevel.coachingPractice,
  );
  static const bell2023Deload = Evidence(
    'Bell L, Strafford BW, Coleman M, Androulakis Korakakis P, Nolan D. '
    '(2023). Integrating deloading into strength and physique sports training '
    'programmes: an international Delphi consensus approach. '
    'Sports Med Open 9:87.',
    EvidenceLevel.expertConsensus,
    verified: false,
  );
  static const schoenfeld2019Frequency = Evidence(
    'Schoenfeld BJ, Grgic J, Krieger J. (2019). How many times per week '
    'should a muscle be trained to maximize muscle hypertrophy? A systematic '
    'review and meta-analysis of studies examining the effects of resistance '
    'training frequency. J Sports Sci 37(11):1286-1295.',
    EvidenceLevel.metaAnalysis,
    verified: false,
  );
  static const moesgaard2022 = Evidence(
    'Moesgaard L, Beck MM, Christiansen L, Aagaard P, Lundbye-Jensen J. '
    '(2022). Effects of periodization on strength and muscle hypertrophy in '
    'volume-equated resistance training programs: a systematic review and '
    'meta-analysis. Sports Med 52(7):1647-1666.',
    EvidenceLevel.metaAnalysis,
    verified: false,
  );
  static const schoenfeld2016Rest = Evidence(
    'Schoenfeld BJ, Pope ZK, Benik FM, et al. (2016). Longer interset rest '
    'periods enhance muscle strength and hypertrophy in resistance-trained '
    'men. J Strength Cond Res 30(7):1805-1812.',
    EvidenceLevel.study,
    verified: false,
  );
  static const sanchezMedina2011 = Evidence(
    'Sánchez-Medina L, González-Badillo JJ. (2011). Velocity loss as an '
    'indicator of neuromuscular fatigue during resistance training. '
    'Med Sci Sports Exerc 43(9):1725-1734.',
    EvidenceLevel.study,
    verified: false,
  );
  static const watson2015Sleep = Evidence(
    'Watson NF, Badr MS, Belenky G, et al. (2015). Recommended amount of sleep '
    'for a healthy adult: a joint consensus statement of the American Academy '
    'of Sleep Medicine and Sleep Research Society. Sleep 38(6):843-844.',
    EvidenceLevel.expertConsensus,
    verified: false,
  );
  static const warmupPractice = Evidence(
    'Series de aproximación ascendentes (más peso, menos repeticiones) antes '
    'de las series de trabajo en ejercicios multiarticulares.',
    EvidenceLevel.coachingPractice,
  );
  static const bickel2011 = Evidence(
    'Bickel CS, Cross JM, Bamman MM. (2011). Exercise dosing to retain '
    'resistance training adaptations in young and older adults. '
    'Med Sci Sports Exerc 43(7):1177-1187.',
    EvidenceLevel.study,
    verified: false,
  );
  static const rpAutoregulation = Evidence(
    'Israetel M, Hoffmann J, Smith CW. Scientific Principles of Hypertrophy '
    'Training (Renaissance Periodization): ajustar el volumen semanal con '
    'bombeo, agujetas y rendimiento.',
    EvidenceLevel.coachingPractice,
    verified: false,
  );
  static const banister1975 = Evidence(
    'Banister EW, Calvert TW, Savage MV, Bach T. (1975). A systems model of '
    'training for athletic performance. Aust J Sports Med 7:57-61. Modelo de '
    'impulso-respuesta (fitness − fatiga); pensado para resistencia, no '
    'validado para hipertrofia.',
    EvidenceLevel.study,
    verified: false,
  );
  static const engine = Evidence(
    'Regla propia del motor de Gainzware.',
    EvidenceLevel.engineAssumption,
  );
}
