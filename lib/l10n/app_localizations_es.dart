// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Songvelope';

  @override
  String get navSongs => 'Canciones';

  @override
  String get navPractice => 'Práctica';

  @override
  String get songsEmptyTitle => 'Aún no hay canciones';

  @override
  String get songsEmptyMessage =>
      'Añade tu primera canción o importa una para empezar.';

  @override
  String get songsAdd => 'Añadir canción';

  @override
  String get songsSearchHint => 'Buscar título, artista, letra…';

  @override
  String get songsFavoritesOnly => 'Favoritas';

  @override
  String get songsNoResults => 'Ninguna canción coincide con la búsqueda.';

  @override
  String get songsSort => 'Ordenar';

  @override
  String get songsSortTitle => 'Título';

  @override
  String get songsSortArtist => 'Artista';

  @override
  String get songsSortRecent => 'Modificadas hace poco';

  @override
  String get songsSortDifficulty => 'Dificultad';

  @override
  String get songNewTitle => 'Nueva canción';

  @override
  String get songEditTitle => 'Editar canción';

  @override
  String get songSave => 'Guardar';

  @override
  String get songCancel => 'Cancelar';

  @override
  String get songDelete => 'Eliminar';

  @override
  String get songEdit => 'Editar';

  @override
  String get songDeleteConfirmTitle => '¿Eliminar la canción?';

  @override
  String get songDeleteConfirmMessage =>
      'La canción va a la papelera. Desde allí puedes recuperarla hasta que se elimine definitivamente.';

  @override
  String get songUntitled => 'Canción sin título';

  @override
  String get fieldTitle => 'Título';

  @override
  String get fieldArtist => 'Artista';

  @override
  String get fieldComposer => 'Compositor';

  @override
  String get fieldLyricist => 'Letrista';

  @override
  String get fieldKey => 'Tonalidad';

  @override
  String get fieldBpm => 'BPM';

  @override
  String get fieldGenre => 'Género';

  @override
  String get fieldLanguage => 'Idioma';

  @override
  String get fieldDifficulty => 'Dificultad';

  @override
  String get fieldDuration => 'Duración (min)';

  @override
  String get fieldCopyright => 'Copyright';

  @override
  String get songBody => 'Letra y acordes (ChordPro)';

  @override
  String get songBodyHint =>
      'Escribe los acordes como [G] entre corchetes, justo antes de la sílaba.\nSepara las secciones con una línea vacía; ponles nombre, por ejemplo Estribillo: o Estrofa:.';

  @override
  String get tagsLabel => 'Etiquetas';

  @override
  String get tagNew => 'Nueva etiqueta';

  @override
  String get tagName => 'Nombre de la etiqueta';

  @override
  String get tagAddHint => 'Escribe la etiqueta y pulsa Intro';

  @override
  String get songMetadata => 'Detalles';

  @override
  String get songMastery => 'Dominio';

  @override
  String get masteryNew => 'Nueva';

  @override
  String get masteryLearning => 'En proceso';

  @override
  String get masterySolid => 'Segura';

  @override
  String get masteryStage => 'Lista para el escenario';

  @override
  String get songTabSheet => 'ChordPro';

  @override
  String get songTabScore => 'Partitura';

  @override
  String get songTabVersions => 'Versiones';

  @override
  String get songTabAttachments => 'Archivos';

  @override
  String get songTabComments => 'Comentarios';

  @override
  String get notationLensStaff => 'Partitura';

  @override
  String get notationLensTab => 'Tablatura';

  @override
  String get notationLensChords => 'Acordes';

  @override
  String get notationEmptyTitle => 'Aún no hay partitura';

  @override
  String get notationEmptyBody =>
      'Importa un archivo MusicXML o Guitar Pro para leer esta canción como partitura, tablatura y acordes.';

  @override
  String get notationUnsupported =>
      'La vista de partitura no está disponible en esta plataforma.';

  @override
  String get notationNoTab =>
      'No hay tablatura para las voces visibles: la tablatura necesita un instrumento con trastes.';

  @override
  String get notationRest => 'Silencio';

  @override
  String get notationAllParts => 'Todas las voces';

  @override
  String get notationEdit => 'Editar partitura';

  @override
  String get notationEditTitle => 'Editor de partituras';

  @override
  String get notationEditSaved => 'Partitura guardada.';

  @override
  String get notationEditAddMeasure => 'Añadir compás';

  @override
  String get notationEditAddNote => 'Añadir nota';

  @override
  String get notationEditAddRest => 'Añadir silencio';

  @override
  String get notationEditDelete => 'Eliminar';

  @override
  String get notationEditToggleRest => 'Nota / silencio';

  @override
  String get notationEditPitchUp => 'Un semitono más agudo';

  @override
  String get notationEditPitchDown => 'Un semitono más grave';

  @override
  String get notationEditOctaveUp => 'Una octava más aguda';

  @override
  String get notationEditOctaveDown => 'Una octava más grave';

  @override
  String get notationEditHint =>
      'Toca una nota para seleccionarla y edítala con la paleta.';

  @override
  String get notationSavePreset => 'Guardar ajuste';

  @override
  String get notationSaveAction => 'Guardar';

  @override
  String get notationPresetNameLabel =>
      'Nombre del ajuste (p. ej. Banda, Coro, Mi voz)';

  @override
  String notationSelected(String note) {
    return 'Seleccionado: $note';
  }

  @override
  String get playbackPlay => 'Reproducir';

  @override
  String get playbackStop => 'Detener';

  @override
  String get playbackTooltip => 'Reproducir las voces visibles';

  @override
  String get playbackTempo => 'Tempo';

  @override
  String playbackTempoValue(int percent) {
    return '$percent %';
  }

  @override
  String get playbackNoNotes =>
      'No hay notas que reproducir en las voces visibles.';

  @override
  String get playbackNoSoundfont =>
      'La reproducción necesita un banco de sonidos: coloca un .sf2 en assets/soundfonts (ver README).';

  @override
  String get playbackError => 'No se pudo iniciar la reproducción.';

  @override
  String get playbackLoop => 'Repetir';

  @override
  String get playbackLoopMeasures => 'Compases del bucle';

  @override
  String get vocalTitle => 'Entrenamiento vocal';

  @override
  String get vocalSubtitle => 'Escalas y pasajes que se adaptan a tu voz';

  @override
  String get vocalRangeLabel => 'Tu tesitura';

  @override
  String get vocalRangeLow => 'La más grave';

  @override
  String get vocalRangeHigh => 'La más aguda';

  @override
  String get vocalSingRange => 'Cantar tu tesitura';

  @override
  String get vocalSectionNormal => 'Calentamiento y agilidad';

  @override
  String get vocalSectionRange => 'Ampliar la tesitura';

  @override
  String get vocalSectionRangeHint =>
      'Van un poco más allá de tu tesitura a propósito: acércate poco a poco.';

  @override
  String vocalReaches(String low, String high) {
    return 'Llega de $low a $high';
  }

  @override
  String get vocalSaveAsSong => 'Guardar como canción';

  @override
  String get vocalSaved => 'Guardado en la biblioteca.';

  @override
  String get vocalPickExercise =>
      'Elige un ejercicio para escucharlo y reproducirlo.';

  @override
  String get vocalSingHint =>
      'Canta tu nota grave más cómoda y después la más aguda.';

  @override
  String get vocalSingListening => 'Escuchando…';

  @override
  String vocalSingCaptured(String low, String high) {
    return 'Registrado: $low–$high';
  }

  @override
  String get vocalSingUse => 'Usar esta tesitura';

  @override
  String get vocalSingNothing =>
      'Aún no hay una nota clara: canta una nota tranquila.';

  @override
  String get vocalMicDenied =>
      'Para reconocer la tesitura, la aplicación necesita el micrófono.';

  @override
  String get vocalExFiveNoteName => 'Escala de cinco notas';

  @override
  String get vocalExFiveNoteDesc =>
      'Do-re-mi-fa-sol, subir y bajar: el clásico.';

  @override
  String get vocalExMajorArpeggioName => 'Arpegio mayor';

  @override
  String get vocalExMajorArpeggioDesc => '1-3-5-8 y vuelta: abre la voz.';

  @override
  String get vocalExOctaveScaleName => 'Escala completa de una octava';

  @override
  String get vocalExOctaveScaleDesc =>
      'La escala completa, subir y bajar una octava.';

  @override
  String get vocalExAgilityRunName => 'Pasaje de agilidad';

  @override
  String get vocalExAgilityRunDesc =>
      'Pasajes rápidos de cinco notas para ganar flexibilidad y claridad.';

  @override
  String get vocalExSustainName => 'Nota mantenida';

  @override
  String get vocalExSustainDesc =>
      'Mantener una nota: para controlar la respiración y la estabilidad.';

  @override
  String get vocalExOctaveLeapName => 'Saltos de octava';

  @override
  String get vocalExOctaveLeapDesc =>
      'Una octava arriba y vuelta, para intervalos limpios.';

  @override
  String get vocalExStretchTopName => 'Llegar más arriba';

  @override
  String get vocalExStretchTopDesc =>
      'Arpegios que pasan un poco de tu nota más aguda.';

  @override
  String get vocalExStretchBottomName => 'Llegar más abajo';

  @override
  String get vocalExStretchBottomDesc =>
      'Figuras suaves que bajan de tu nota más grave.';

  @override
  String get vocalExSirenOctaveName => 'Sirenas de octava';

  @override
  String get vocalExSirenOctaveDesc =>
      'Deslizar la voz una octava: estira los dos extremos de tu tesitura.';

  @override
  String get exercisesTitle => 'Ejercicios';

  @override
  String get profileVoice => 'Voz';

  @override
  String get profileFlute => 'Flauta travesera';

  @override
  String get profileGuitar => 'Guitarra';

  @override
  String get profilePiano => 'Piano';

  @override
  String get vocalPlayRange => 'Tocar tu extensión';

  @override
  String get vocalPlayHint => 'Toca tu nota más grave y después la más aguda.';

  @override
  String get vocalMidiNoDevice =>
      'Conecta un instrumento MIDI para registrar tu extensión.';

  @override
  String get exScale5Name => 'Escala de cinco notas';

  @override
  String get exScale5Desc =>
      'Cinco notas, subir y bajar: un buen calentamiento.';

  @override
  String get exScale8Name => 'Escala de una octava';

  @override
  String get exScale8Desc => 'La escala completa, subir y bajar una octava.';

  @override
  String get exArpeggioName => 'Arpegio';

  @override
  String get exArpeggioDesc => '1-3-5-8 y vuelta, para una afinación estable.';

  @override
  String get exAgilityName => 'Pasaje de agilidad';

  @override
  String get exAgilityDesc =>
      'Pasajes rápidos para la velocidad de dedos y lengua y la regularidad.';

  @override
  String get exOctaveName => 'Saltos de octava';

  @override
  String get exOctaveDesc =>
      'Una octava arriba y vuelta, para intervalos limpios.';

  @override
  String get exReachUpName => 'Llegar más arriba';

  @override
  String get exReachUpDesc =>
      'Arpegios que pasan un poco de tu nota más aguda.';

  @override
  String get exReachDownName => 'Llegar más abajo';

  @override
  String get exReachDownDesc =>
      'Figuras suaves que bajan de tu nota más grave.';

  @override
  String get instrumentView => 'Vista para';

  @override
  String get instrumentAll => 'Todos';

  @override
  String get instrumentGuitar => 'Guitarra';

  @override
  String get instrumentPiano => 'Piano';

  @override
  String get instrumentVoice => 'Canto';

  @override
  String get instrumentBass => 'Bajo';

  @override
  String get instrumentDrums => 'Batería';

  @override
  String get songTranspose => 'Transportar';

  @override
  String get songNoSheet => 'Aún no hay letra ni acordes.';

  @override
  String get versionsTitle => 'Versiones';

  @override
  String get versionNew => 'Nueva versión';

  @override
  String get versionName => 'Nombre de la versión';

  @override
  String get versionActive => 'Se muestra';

  @override
  String get versionMakeActive => 'Mostrar';

  @override
  String get versionsEmpty => 'De momento solo existe el original.';

  @override
  String get versionExamples => 'p. ej. Acústica, Coro, Navidad';

  @override
  String get attachmentsTitle => 'Archivos';

  @override
  String get attachmentAdd => 'Añadir archivo';

  @override
  String get attachmentsEmpty => 'Aún no hay archivos adjuntos.';

  @override
  String get attachmentAddLink => 'Añadir enlace';

  @override
  String get attachmentLinkUrl => 'URL';

  @override
  String get attachmentDownload => 'Descargar para usar sin conexión';

  @override
  String get attachmentRemoveDownload => 'Quitar la descarga';

  @override
  String get attachmentCacheFailed => 'No se pudo descargar este adjunto.';

  @override
  String get songTabVoices => 'Voces';

  @override
  String get voicesEmpty => 'Aquí aparecen las voces de la partitura.';

  @override
  String get voicesEmptyHint =>
      'Añade una partitura, por ejemplo un archivo MusicXML. Así podrás asignar grabaciones y PDF a una voz, y al practicar se abrirá la tuya.';

  @override
  String get voiceAdd => 'Añadir voz';

  @override
  String get voiceAddCustom => 'Sección propia…';

  @override
  String get voiceSplitInTwo => 'Dividir en dos voces';

  @override
  String get voiceAddPart => 'Añadir una subvoz';

  @override
  String get voiceName => 'Nombre de la voz';

  @override
  String get voiceRename => 'Cambiar nombre';

  @override
  String get voiceDelete => 'Eliminar';

  @override
  String get voiceDeleteConfirm =>
      '¿Eliminar esta subvoz? Sus archivos se conservan y quedan a disposición de todas las voces.';

  @override
  String get voiceDeleteSectionConfirm =>
      '¿Eliminar esta sección y sus subvoces? Los archivos se conservan y quedan a disposición de todas las voces.';

  @override
  String get voiceAll => 'Todas las voces';

  @override
  String get voiceAssign => 'Asignar a una voz';

  @override
  String voiceFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '1 archivo',
      zero: 'Sin archivos',
    );
    return '$_temp0';
  }

  @override
  String voiceSharedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos compartidos',
      one: '1 archivo compartido',
      zero: 'Sin archivos compartidos',
    );
    return '$_temp0';
  }

  @override
  String get voicePresetSoprano => 'Soprano';

  @override
  String get voicePresetMezzoSoprano => 'Mezzosoprano';

  @override
  String get voicePresetAlto => 'Contralto';

  @override
  String get voicePresetTenor => 'Tenor';

  @override
  String get voicePresetBaritone => 'Barítono';

  @override
  String get voicePresetBass => 'Bajo';

  @override
  String get practiceTitle => 'Práctica';

  @override
  String get practiceEmptyTitle => 'Hora de practicar';

  @override
  String get practiceEmptyMessage =>
      'Elige una canción para empezar una sesión de práctica.';

  @override
  String get collaborateEmptyTitle => 'Aún no hay espacios de trabajo';

  @override
  String get collaborateEmptyMessage =>
      'Crea una banda, un coro o un conjunto para trabajar en común.';

  @override
  String get collaborateCreate => 'Crear espacio de trabajo';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsAppearance => 'Aspecto';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get editorPreviewShow => 'Vista previa';

  @override
  String get editorPreviewHide => 'Editar';

  @override
  String get editorInsert => 'Insertar';

  @override
  String get editorInsertChord => 'Acorde';

  @override
  String get editorInsertComment => 'Comentario';

  @override
  String get editorInsertDynamics => 'Dinámica';

  @override
  String get editorInsertRepeat => 'Repetición';

  @override
  String get editorInsertJump => 'Salto';

  @override
  String get editorInsertTab => 'Tablatura';

  @override
  String get tabBuilderTitle => 'Editor de tablatura';

  @override
  String get tabBuilderInsert => 'Insertar';

  @override
  String get tabBuilderLabel => 'Nombre (opcional)';

  @override
  String get tabBuilderAddColumn => 'Añadir columna';

  @override
  String get tabBuilderRemoveColumn => 'Quitar columna';

  @override
  String get tabBuilderPreview => 'Vista previa';

  @override
  String get tabBuilderSelectHint => 'Toca una casilla y escribe un traste.';

  @override
  String get secVerse => 'Estrofa';

  @override
  String get secChorus => 'Estribillo';

  @override
  String get secPreChorus => 'Pre-estribillo';

  @override
  String get secBridge => 'Puente';

  @override
  String get secIntro => 'Intro';

  @override
  String get secOutro => 'Outro';

  @override
  String get secSolo => 'Solo';

  @override
  String get songsLayoutList => 'Lista';

  @override
  String get songsLayoutGrid => 'Cuadrícula';

  @override
  String get collectionAll => 'Todas';

  @override
  String get collectionRecent => 'Recientes';

  @override
  String get collectionLearning => 'En proceso';

  @override
  String get collectionStage => 'Listas para el escenario';

  @override
  String get songNashville => 'Nashville';

  @override
  String get songNashvilleHint =>
      'Indica una tonalidad para ver los números de Nashville.';

  @override
  String get songSimplifyChords => 'Simplificar';

  @override
  String get songSimplifyChordsHint =>
      'Mostrar solo acordes básicos (p. ej. Am7 pasa a Am)';

  @override
  String get commentsEmpty => 'Aún no hay comentarios.';

  @override
  String get commentAdd => 'Añadir comentario';

  @override
  String get commentHint => 'Escribe una nota o una pregunta…';

  @override
  String get commentResolve => 'Resolver';

  @override
  String get commentReopen => 'Volver a abrir';

  @override
  String get commentResolved => 'Resuelto';

  @override
  String get songImportFailed => 'No se pudo leer el archivo.';

  @override
  String get songExport => 'Exportar';

  @override
  String get songExportMidiNoChords => 'No hay acordes para exportar a MIDI.';

  @override
  String get songExported => 'Exportado.';

  @override
  String get importPhoto => 'Escanear una foto (IA)';

  @override
  String get importPdf => 'Importar un PDF (IA)';

  @override
  String get songImportUnsupportedGuitarPro =>
      'Este formato de Guitar Pro aún no es compatible: expórtalo como .gp (Guitar Pro 7+) o MusicXML.';

  @override
  String get importAiRunning => 'Transcribiendo con IA…';

  @override
  String get importAiFailed => 'La importación con IA ha fallado.';

  @override
  String get importAiHint =>
      'El escaneo con IA necesita un proxy: configúralo en los ajustes.';

  @override
  String get stageMode => 'Modo escenario';

  @override
  String get settingsAi => 'Asistente de IA';

  @override
  String get settingsAiHint =>
      'Tu clave de Anthropic se queda en el servidor proxy, nunca en este dispositivo.';

  @override
  String get settingsAiUrl => 'URL del proxy';

  @override
  String get settingsAiToken => 'Token de la aplicación (opcional)';

  @override
  String get settingsAiModel => 'Modelo (opcional)';

  @override
  String get settingsAiActive => 'IA activa';

  @override
  String get settingsAiInactive => 'Sin configurar';

  @override
  String get settingsSave => 'Guardar';

  @override
  String get settingsSaved => 'Guardado.';

  @override
  String get settingsDiagnostics => 'Diagnóstico';

  @override
  String get settingsViewLogs => 'Ver registros';

  @override
  String get settingsReplayIntro => 'Ver de nuevo la introducción';

  @override
  String get settingsReplayIntroHint =>
      'Vuelve a mostrar el recorrido de bienvenida del primer inicio.';

  @override
  String get settingsOpenSourceLicenses => 'Licencias de código abierto';

  @override
  String get settingsOpenSourceLicensesHint =>
      'Licencias de Verovio y otros componentes de código abierto.';

  @override
  String get settingsBackupExport => 'Copia de la biblioteca';

  @override
  String get settingsBackupExportHint =>
      'Exportar todas las canciones a un archivo JSON';

  @override
  String get settingsBackupRestore => 'Restaurar desde una copia';

  @override
  String get settingsBackupRestoreHint =>
      'Importar canciones de un archivo de copia';

  @override
  String get settingsBackupInvalid =>
      'Este archivo no es una copia válida de la biblioteca.';

  @override
  String settingsBackupRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones restauradas',
      one: '1 canción restaurada',
      zero: 'No se restauró ninguna canción',
    );
    return '$_temp0';
  }

  @override
  String get settingsFullBackup => 'Copia completa (todos los datos)';

  @override
  String get settingsFullBackupHint =>
      'Exportar todas las canciones, setlists, eventos y más';

  @override
  String get settingsFullRestore => 'Restaurar copia completa';

  @override
  String get settingsFullRestoreHint =>
      'Sustituye TODOS los datos actuales por la copia';

  @override
  String get settingsFullRestoreMismatch =>
      'Esta copia procede de otra versión de la aplicación.';

  @override
  String get settingsFullRestoreConfirmTitle => '¿Sustituir todos los datos?';

  @override
  String get settingsFullRestoreConfirmBody =>
      'Al restaurar se borra todo lo que hay en la aplicación y se carga la copia en su lugar. No se puede deshacer.';

  @override
  String get settingsFullRestoreConfirm => 'Sustituir todo';

  @override
  String settingsFullRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas restauradas',
      one: '1 fila restaurada',
      zero: 'Copia restaurada',
    );
    return '$_temp0';
  }

  @override
  String get settingsOfflineCache => 'Caché sin conexión';

  @override
  String settingsOfflineCacheHint(String size) {
    return 'Los adjuntos descargados ocupan $size.';
  }

  @override
  String get settingsClearCache => 'Vaciar';

  @override
  String get settingsCacheCleared => 'Caché sin conexión vaciada';

  @override
  String get settingsWebDavTitle => 'Sincronización WebDAV';

  @override
  String get settingsWebDavHint =>
      'Sincroniza toda tu biblioteca con tu propio Nextcloud, ownCloud, Synology o NAS. Tus datos de acceso se quedan en este dispositivo.';

  @override
  String get settingsWebDavUrl => 'URL de WebDAV';

  @override
  String get settingsWebDavUser => 'Nombre de usuario';

  @override
  String get settingsWebDavPassword => 'Contraseña';

  @override
  String get settingsWebDavFolder => 'Carpeta (opcional)';

  @override
  String get settingsWebDavSave => 'Guardar';

  @override
  String get settingsWebDavTest => 'Probar';

  @override
  String get settingsWebDavPush => 'Subir';

  @override
  String get settingsWebDavPull => 'Descargar';

  @override
  String get settingsWebDavSaved => 'Ajustes de WebDAV guardados';

  @override
  String get settingsWebDavTestOk => 'Conexión correcta';

  @override
  String get settingsWebDavTestFail =>
      'La conexión ha fallado. Comprueba la URL y los datos de acceso.';

  @override
  String get settingsWebDavPushOk => 'Biblioteca subida';

  @override
  String get settingsWebDavPushFail =>
      'No se pudo subir. Comprueba la conexión.';

  @override
  String get settingsWebDavPullOk => 'Biblioteca restaurada desde WebDAV';

  @override
  String get settingsWebDavPullIncompatible =>
      'Esta copia procede de otra versión de la aplicación.';

  @override
  String get settingsWebDavPullNotFound =>
      'Aún no hay ninguna copia en el servidor.';

  @override
  String get settingsWebDavPullFail =>
      'No se pudo descargar. Comprueba la conexión.';

  @override
  String get settingsWebDavPullConfirmTitle => '¿Sustituir los datos locales?';

  @override
  String get settingsWebDavPullConfirmBody =>
      'Al descargar, todo lo que hay en este dispositivo se sustituye por la copia de WebDAV. No se puede deshacer.';

  @override
  String get onboardingSkip => 'Omitir';

  @override
  String get onboardingNext => 'Siguiente';

  @override
  String get onboardingStart => 'Empezar';

  @override
  String get onboardingSlide1Title => 'Todo tu cancionero';

  @override
  String get onboardingSlide1Body =>
      'Acordes, letras y tablaturas en un solo lugar: transporte, cejilla y Nashville con un toque.';

  @override
  String get onboardingSlide2Title => 'Practica mejor';

  @override
  String get onboardingSlide2Body =>
      'Afinador, metrónomo, bucles A/B, entrenador de velocidad y progreso.';

  @override
  String get onboardingSlide3Title => 'Cada concierto bajo control';

  @override
  String get onboardingSlide3Body =>
      'Setlists, modo escenario, eventos y ensayos, para ti y tu banda.';

  @override
  String get onboardingNameTitle => '¡Te damos la bienvenida!';

  @override
  String get onboardingNameBody =>
      '¿Cómo quieres que te llamemos? Puedes cambiarlo cuando quieras.';

  @override
  String get onboardingNameLabel => 'Tu nombre';

  @override
  String get profileNoName => 'Añadir tu nombre';

  @override
  String get profileLocalAccount => 'En este dispositivo';

  @override
  String get profileEditName => 'Editar nombre';

  @override
  String get settingsAccessibility => 'Accesibilidad';

  @override
  String get settingsReset => 'Restablecer';

  @override
  String get settingsTextSize => 'Tamaño del texto';

  @override
  String get settingsReadableFont => 'Letra fácil de leer';

  @override
  String get settingsReadableFontHint =>
      'Usa el tipo de letra Lexend, muy legible.';

  @override
  String get settingsHighContrast => 'Contraste alto';

  @override
  String get settingsReduceMotion => 'Reducir movimiento';

  @override
  String get settingsSecurity => 'Seguridad';

  @override
  String get settingsAppLock => 'Bloqueo de la aplicación';

  @override
  String get settingsAppLockHint =>
      'Pedir biometría o el código del dispositivo al abrir la aplicación.';

  @override
  String get settingsAppLockUnavailable =>
      'En este dispositivo no hay biometría ni código configurados.';

  @override
  String get securityLockTimeout => 'Bloquear tras una ausencia de';

  @override
  String get securityLockGraceImmediate => 'Inmediatamente';

  @override
  String securityLockGraceMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get securityLockTitle => 'Bloqueada';

  @override
  String get securityLockSubtitle => 'Identifícate para continuar.';

  @override
  String get securityLockUnlock => 'Desbloquear';

  @override
  String get securityLockReason => 'Desbloquear Songvelope';

  @override
  String get stageBrightnessBoost => 'Aumentar el brillo';

  @override
  String get songTempo => 'Tempo';

  @override
  String get stagePrevSong => 'Canción anterior';

  @override
  String get stageNextSong => 'Canción siguiente';

  @override
  String get stageSetlistEmpty => 'No hay canciones en esta setlist';

  @override
  String get chordDiagramsTitle => 'Diagramas de acordes';

  @override
  String get chordDiagramsShow => 'Mostrar diagramas de acordes';

  @override
  String get metronomeTitle => 'Metrónomo';

  @override
  String get metronomeTapTempo => 'Marcar el tempo';

  @override
  String get metronomeBeatsPerBar => 'Tiempos por compás';

  @override
  String get metronomeCountIn => 'Cuenta previa';

  @override
  String get metronomeCountInOff => 'No';

  @override
  String metronomeCountInBars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count compases',
      one: '1 compás',
    );
    return '$_temp0';
  }

  @override
  String get eventsTitle => 'Eventos';

  @override
  String get eventsEmptyTitle => 'Aún no hay eventos';

  @override
  String get eventsEmptyMessage =>
      'Planifica un ensayo o un concierto: aparecerá en el calendario.';

  @override
  String get eventAdd => 'Añadir evento';

  @override
  String get eventReminderBody => 'Es mañana';

  @override
  String get eventEdit => 'Editar evento';

  @override
  String get eventExportIcs => 'Añadir al calendario';

  @override
  String get eventsExportAll => 'Exportar calendario (.ics)';

  @override
  String get eventDeleteTitle => '¿Eliminar el evento?';

  @override
  String eventDeleteBody(Object name) {
    return '«$name» se eliminará del calendario.';
  }

  @override
  String get eventTypeGig => 'Concierto';

  @override
  String get eventTypeService => 'Misa o culto';

  @override
  String get eventTypeRehearsal => 'Ensayo';

  @override
  String get eventTypeOther => 'Otro';

  @override
  String get eventTypeLabel => 'Tipo';

  @override
  String get eventStartLabel => 'Inicio';

  @override
  String get eventEndLabel => 'Fin';

  @override
  String get eventNoEnd => 'Sin hora de fin';

  @override
  String get eventRsvpHeading => 'Tu respuesta';

  @override
  String get eventRsvpYes => 'Voy';

  @override
  String get eventRsvpMaybe => 'Quizá';

  @override
  String get eventRsvpNo => 'No voy';

  @override
  String get eventRsvpNone => 'Toca para responder';

  @override
  String get eventLogisticsHeading => 'LOGÍSTICA';

  @override
  String get eventFieldLocation => 'Lugar';

  @override
  String get eventFieldMeetingPoint => 'Punto de encuentro';

  @override
  String get eventFieldContact => 'Contacto';

  @override
  String get eventFieldClothing => 'Vestimenta';

  @override
  String get eventFieldEquipment => 'Equipo';

  @override
  String get eventFieldTravel => 'Cómo llegar';

  @override
  String get eventFieldParking => 'Aparcamiento';

  @override
  String get eventFieldCatering => 'Comida y bebida';

  @override
  String get eventFieldNotes => 'Notas';

  @override
  String get eventLogisticsEmpty =>
      'Aún no hay datos: toca Editar para añadir lugar, contactos y logística.';

  @override
  String get eventSetlistsHeading => 'SETLISTS';

  @override
  String get eventSetlistsEmpty => 'Aún no hay ninguna setlist vinculada.';

  @override
  String get eventAttachSetlist => 'Vincular setlist';

  @override
  String get eventCreateSetlist => 'Nueva setlist para este evento';

  @override
  String get eventDetachSetlist => 'Desvincular del evento';

  @override
  String get eventAttachPickTitle => 'Vincular una setlist';

  @override
  String get eventAttachNoneAvailable =>
      'Todas las setlists ya están vinculadas a un evento.';

  @override
  String get eventDocumentsHeading => 'DOCUMENTOS';

  @override
  String get eventDocumentsEmpty => 'Aún no hay documentos.';

  @override
  String get eventDocumentAdd => 'Añadir documento';

  @override
  String get eventDocKindRunsheet => 'Programa';

  @override
  String get eventDocKindStageplan => 'Plano de escenario';

  @override
  String get eventDocKindDocument => 'Documento';

  @override
  String get eventDocKindLink => 'Enlace';

  @override
  String get permissionCameraDenied =>
      'Para escanear fotos se necesita permiso para usar la cámara.';

  @override
  String get tunerTitle => 'Afinador';

  @override
  String get tunerListening => 'Toca una nota…';

  @override
  String get tunerNoSignal => 'Esperando una nota clara.';

  @override
  String get tunerInTune => 'Afinado';

  @override
  String get tunerMicDenied => 'Para afinar se necesita acceso al micrófono.';

  @override
  String get tunerOpenSettings => 'Abrir ajustes';

  @override
  String get tuningChromatic => 'Cromático';

  @override
  String get tuningGuitar => 'Guitarra';

  @override
  String get tuningGuitarDropD => 'Guitarra (Drop D)';

  @override
  String get tuningBass => 'Bajo';

  @override
  String get tuningUkulele => 'Ukelele';

  @override
  String get tuningViolin => 'Violín';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get commonLoading => 'Cargando…';

  @override
  String get commonErrorTitle => 'Algo ha ido mal';

  @override
  String get commonErrorMessage => 'Inténtalo de nuevo.';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get a11yClose => 'Cerrar';

  @override
  String get a11yClearSearch => 'Borrar búsqueda';

  @override
  String get a11yClear => 'Borrar';

  @override
  String get a11yRemove => 'Quitar';

  @override
  String get a11yDelete => 'Eliminar';

  @override
  String get a11yAdd => 'Añadir';

  @override
  String get a11yIncrease => 'Aumentar';

  @override
  String get a11yDecrease => 'Reducir';

  @override
  String get a11yTransposeUp => 'Transportar hacia arriba';

  @override
  String get a11yTransposeDown => 'Transportar hacia abajo';

  @override
  String get a11yToggleFavorite => 'Marcar o quitar favorita';

  @override
  String get a11yPlay => 'Reproducir';

  @override
  String get a11yPause => 'Pausa';

  @override
  String get a11yDifficulty => 'Indicar la dificultad';

  @override
  String a11yChartSummary(String title, int total, int days, int peak) {
    return '$title. $total minutos en total en $days períodos activos, máximo $peak minutos.';
  }

  @override
  String a11yChartEmpty(String title) {
    return '$title. Aún no hay datos.';
  }

  @override
  String get practiceThisWeek => 'Esta semana';

  @override
  String get practiceStreak => 'Días seguidos';

  @override
  String get practiceLevel => 'Nivel';

  @override
  String get practiceRecentSessions => 'Últimas sesiones';

  @override
  String get practiceNoSessions =>
      'Aún no hay sesiones de práctica. Empieza una para registrar tu tiempo.';

  @override
  String get practiceSessionTitle => 'Sesión de práctica';

  @override
  String get practiceSessionReady => 'Listo';

  @override
  String get practiceSessionRunning => 'Practicando';

  @override
  String get practiceSessionPaused => 'En pausa';

  @override
  String get practiceSessionFinish => 'Terminar';

  @override
  String get practiceSessionDiscard => 'Descartar';

  @override
  String get practiceSessionDiscardTitle => '¿Descartar la sesión?';

  @override
  String get practiceSessionDiscardBody =>
      'Este tiempo de práctica no se guardará.';

  @override
  String get practiceSessionSaveTitle => 'Guardar sesión';

  @override
  String get practiceSessionNoteHint => 'Añadir una nota (opcional)';

  @override
  String get practiceSessionSaved => 'Sesión guardada';

  @override
  String get speedTrainerTitle => 'Entrenador de velocidad';

  @override
  String get speedTrainerStartBpm => 'BPM inicial';

  @override
  String get speedTrainerTargetBpm => 'BPM objetivo';

  @override
  String get speedTrainerIncrement => 'Incremento';

  @override
  String get speedTrainerBarsPerStep => 'Compases por paso';

  @override
  String get speedTrainerStep => 'Paso';

  @override
  String get speedTrainerDone => 'Objetivo alcanzado';

  @override
  String get intonationTitle => 'Entrenador de afinación';

  @override
  String get intonationTarget => 'Nota objetivo';

  @override
  String get intonationListening => 'Canta o toca la nota objetivo…';

  @override
  String get intonationInTune => 'Justo en la nota';

  @override
  String get intonationSingHigher => 'Un poco más agudo';

  @override
  String get intonationSingLower => 'Un poco más grave';

  @override
  String get intonationHoldScore => 'Mantener la nota';

  @override
  String get intonationHoldHint =>
      'Mantén la nota cerca del objetivo para subir tu puntuación.';

  @override
  String get intonationAccuracy => 'Precisión';

  @override
  String get intonationInTuneRatio => 'Afinado';

  @override
  String get intonationReset => 'Restablecer puntuación';

  @override
  String get intonationMicDenied =>
      'Para ver los resultados en directo se necesita el micrófono.';

  @override
  String get progressTitle => 'Progreso';

  @override
  String get progressSubtitle => 'Gráficos, tasa de éxito y dominio';

  @override
  String get progressEmpty =>
      'Aún no hay datos de práctica. Registra unas sesiones para ver tu progreso.';

  @override
  String get progressTotalTime => 'Tiempo total';

  @override
  String get progressSessions => 'Sesiones';

  @override
  String get progressActiveDays => 'Días activos';

  @override
  String get progressSuccessRate => 'Tasa de éxito';

  @override
  String get progressDailyTitle => 'Últimos 14 días';

  @override
  String get progressWeeklyTitle => 'Minutos por semana';

  @override
  String get progressTopSongs => 'Las más practicadas';

  @override
  String get progressMinutes => 'min';

  @override
  String get progressNoData => '—';

  @override
  String progressSongSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones',
      one: '1 sesión',
    );
    return '$_temp0';
  }

  @override
  String get achievementsTitle => 'Logros';

  @override
  String get achievementsSubtitle => 'Insignias y objetivo semanal';

  @override
  String achievementsProgress(int earned, int total) {
    return '$earned de $total conseguidos';
  }

  @override
  String get weeklyGoalTitle => 'Objetivo semanal';

  @override
  String get weeklyGoalReached => 'Objetivo de esta semana alcanzado';

  @override
  String weeklyGoalRemaining(int minutes) {
    return 'Faltan $minutes min esta semana';
  }

  @override
  String get weeklyGoalEdit => 'Fijar objetivo semanal';

  @override
  String get weeklyGoalDialogLabel => 'Minutos por semana';

  @override
  String weeklyGoalProgressLabel(int done, int goal) {
    return '$done / $goal min';
  }

  @override
  String get badgeFirstSessionName => 'Primeros pasos';

  @override
  String get badgeFirstSessionDesc => 'Registra tu primera sesión de práctica';

  @override
  String get badgeSessions10Name => 'Va en serio';

  @override
  String get badgeSessions10Desc => 'Practica 10 sesiones';

  @override
  String get badgeSessions50Name => 'Con dedicación';

  @override
  String get badgeSessions50Desc => 'Practica 50 sesiones';

  @override
  String get badgeStreak3Name => 'En racha';

  @override
  String get badgeStreak3Desc => 'Practica 3 días seguidos';

  @override
  String get badgeStreak7Name => 'Campeón de la semana';

  @override
  String get badgeStreak7Desc => 'Practica 7 días seguidos';

  @override
  String get badgeStreak30Name => 'Imparable';

  @override
  String get badgeStreak30Desc => 'Practica 30 días seguidos';

  @override
  String get badgeMinutes60Name => 'Primera hora';

  @override
  String get badgeMinutes60Desc => 'Practica 60 minutos en total';

  @override
  String get badgeMinutes600Name => 'Diez horas';

  @override
  String get badgeMinutes600Desc => 'Practica 10 horas en total';

  @override
  String get badgeLevel5Name => 'En ascenso';

  @override
  String get badgeLevel5Desc => 'Alcanza el nivel 5';

  @override
  String get badgeLevel10Name => 'Virtuosismo';

  @override
  String get badgeLevel10Desc => 'Alcanza el nivel 10';

  @override
  String get badgeSongs5Name => 'A descubrir';

  @override
  String get badgeSongs5Desc => 'Practica 5 canciones distintas';

  @override
  String get loopTitle => 'Bucle A/B';

  @override
  String get loopOpenAction => 'Practicar con bucle A/B';

  @override
  String get loopSetA => 'Fijar A';

  @override
  String get loopSetB => 'Fijar B';

  @override
  String get loopEnabled => 'Bucle';

  @override
  String get loopSave => 'Guardar bucle';

  @override
  String get loopSavedTitle => 'Bucles guardados';

  @override
  String get loopNoSaved => 'Aún no hay bucles guardados.';

  @override
  String get loopSpeed => 'Velocidad';

  @override
  String get loopHint =>
      'Fija A y B en la posición actual; arrastra la forma de onda para moverte.';

  @override
  String get loopPrepareFailed => 'No se pudo cargar el archivo de audio.';

  @override
  String get setlistsTitle => 'Setlists';

  @override
  String get setlistCreate => 'Nueva setlist';

  @override
  String get setlistRename => 'Cambiar nombre de la setlist';

  @override
  String get setlistNameLabel => 'Nombre de la setlist';

  @override
  String get setlistsEmptyTitle => 'Aún no hay setlists';

  @override
  String get setlistsEmptyMessage =>
      'Prepara un orden y deja que Smart Setlist revise las tonalidades y los tiempos.';

  @override
  String get setlistDelete => 'Eliminar';

  @override
  String get setlistDeleteTitle => '¿Eliminar la setlist?';

  @override
  String setlistDeleteBody(String name) {
    return '«$name» va a la papelera con su orden. Desde allí puedes recuperarla.';
  }

  @override
  String setlistSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Sin canciones',
    );
    return '$_temp0';
  }

  @override
  String get setlistAddSong => 'Añadir canciones';

  @override
  String setlistAddSelected(int count) {
    return 'Añadir $count';
  }

  @override
  String get setlistRemoveSong => 'Quitar de la setlist';

  @override
  String get setlistUnknownSong => 'Canción desconocida';

  @override
  String get setlistBuilderEmptyTitle => 'Setlist vacía';

  @override
  String get setlistBuilderEmptyMessage =>
      'Añade canciones para ver la duración, la curva de tempo y el análisis de tonalidades.';

  @override
  String setlistBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get setlistPickerSearch => 'Buscar canciones';

  @override
  String get setlistPickerEmpty => 'No hay canciones que coincidan';

  @override
  String get setlistAnalysisTitle => 'Smart Setlist';

  @override
  String get setlistTotalRuntime => 'Duración';

  @override
  String get setlistSongs => 'Canciones';

  @override
  String get setlistChangeover => 'Cambio';

  @override
  String get setlistTempoCurve => 'Curva de tempo';

  @override
  String get setlistKeyFlowSmooth =>
      'Las tonalidades se suceden con naturalidad.';

  @override
  String setlistAwkwardJumps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios de tonalidad bruscos',
      one: '1 cambio de tonalidad brusco',
    );
    return '$_temp0 por revisar.';
  }

  @override
  String setlistKeyJumpWarning(int distance) {
    return 'Cambio a una tonalidad lejana ($distance/6 en el círculo de quintas)';
  }

  @override
  String get setlistExportRunSheet => 'Exportar programa (PDF)';

  @override
  String get offlineDownload => 'Descargar para usar sin conexión';

  @override
  String get offlineDownloadTitle => 'Descargando para usar sin conexión';

  @override
  String offlineDownloadProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String offlineDownloadDone(int succeeded, int requested) {
    String _temp0 = intl.Intl.pluralLogic(
      succeeded,
      locale: localeName,
      other: '$succeeded archivos descargados',
      one: '1 archivo descargado',
    );
    return '$_temp0 de $requested';
  }

  @override
  String get offlineDownloadNothing => 'Todo está ya disponible sin conexión.';

  @override
  String get setlistRun => 'Tocar la setlist';

  @override
  String get rehearsalsTitle => 'Ensayos';

  @override
  String get rehearsalCreate => 'Nuevo ensayo';

  @override
  String get rehearsalsEmptyTitle => 'Aún no hay ensayos';

  @override
  String get rehearsalsEmptyMessage =>
      'Planifica un ensayo con orden del día, objetivos, canciones y tareas.';

  @override
  String get rehearsalDelete => 'Eliminar';

  @override
  String get rehearsalDeleteTitle => '¿Eliminar el ensayo?';

  @override
  String rehearsalDeleteBody(String name) {
    return 'Se eliminarán «$name» y sus tareas.';
  }

  @override
  String get rehearsalTitleLabel => 'Título';

  @override
  String get rehearsalNoSchedule => 'Sin fecha fijada';

  @override
  String get rehearsalEdit => 'Editar ensayo';

  @override
  String get rehearsalScheduleLabel => 'Fecha y hora';

  @override
  String get rehearsalAgendaLabel => 'Orden del día';

  @override
  String get rehearsalGoalsLabel => 'Objetivos';

  @override
  String get rehearsalFollowUpLabel => 'Seguimiento';

  @override
  String get rehearsalPlanHeading => 'PLAN';

  @override
  String get rehearsalPlanEmpty =>
      'Aún no hay orden del día, objetivos ni seguimiento. Toca Editar para añadirlos.';

  @override
  String get rehearsalRepertoireHeading => 'REPERTORIO';

  @override
  String get rehearsalAddSongs => 'Añadir canciones';

  @override
  String get rehearsalRepertoireEmpty => 'Aún no hay canciones elegidas.';

  @override
  String get rehearsalTasksHeading => 'TAREAS';

  @override
  String get rehearsalTasksEmpty => 'Aún no hay tareas.';

  @override
  String get rehearsalRemoveTask => 'Quitar';

  @override
  String get rehearsalAddTaskHint => 'Añadir una tarea';

  @override
  String rehearsalProgress(int done, int total) {
    return '$done/$total hechas';
  }

  @override
  String get pollsTitle => 'Encuestas de disponibilidad';

  @override
  String get pollCreate => 'Nueva encuesta';

  @override
  String get pollsEmptyTitle => 'Aún no hay encuestas';

  @override
  String get pollsEmptyMessage =>
      'Propón varias fechas y deja que cada persona marque cuándo puede.';

  @override
  String get pollDelete => 'Eliminar';

  @override
  String get pollDeleteTitle => '¿Eliminar la encuesta?';

  @override
  String pollDeleteBody(String name) {
    return 'Se eliminarán «$name» y sus respuestas.';
  }

  @override
  String get pollTitleLabel => '¿De qué se trata?';

  @override
  String get pollOptionsHeading => 'FECHAS PROPUESTAS';

  @override
  String get pollNoOptions =>
      'Aún no hay fechas. Añade al menos una para guardar.';

  @override
  String get pollAddOption => 'Añadir una fecha';

  @override
  String pollOptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fechas',
      one: '1 fecha',
      zero: 'Sin fechas',
    );
    return '$_temp0';
  }

  @override
  String pollResponseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count respuestas',
      one: '1 respuesta',
      zero: 'Aún no hay respuestas',
    );
    return '$_temp0';
  }

  @override
  String get pollVoteYes => 'Sí';

  @override
  String get pollVoteMaybe => 'Quizá';

  @override
  String get pollVoteNo => 'No';

  @override
  String get pollBestOption => 'La mejor';

  @override
  String pollTally(int yes, int maybe, int no) {
    return '$yes sí · $maybe quizá · $no no';
  }

  @override
  String get versionOriginal => 'Original';

  @override
  String get versionOriginalHint =>
      'Tal como está guardada la canción. Las versiones nunca la cambian.';

  @override
  String get versionPersonal => 'Solo para mí';

  @override
  String get versionDefault => 'Predeterminada del grupo';

  @override
  String get versionMakeDefault => 'Usar como predeterminada del grupo';

  @override
  String get versionClearDefault => 'Sin predeterminada (tocar el original)';

  @override
  String get versionEdit => 'Editar versión';

  @override
  String get versionCopyOwn => 'Copiar como versión propia';

  @override
  String versionCopyTo(String group) {
    return 'Copiar a $group';
  }

  @override
  String get versionCopied => 'Copiada.';

  @override
  String versionCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String get versionDeleted => 'Versión eliminada.';

  @override
  String get undo => 'Deshacer';

  @override
  String get versionPolicy => '¿Quién puede editar?';

  @override
  String get versionPolicyLocked => 'Bloqueada';

  @override
  String get versionPolicyLockedHint =>
      'Nadie. También los responsables tienen que desbloquearla primero.';

  @override
  String get versionPolicyLeaders => 'Solo responsables';

  @override
  String get versionPolicyLeadersHint =>
      'Responsables del grupo y administradores.';

  @override
  String get versionPolicyAll => 'Todos';

  @override
  String get versionPolicyAllHint => 'Cualquier miembro del grupo.';

  @override
  String get versionReadOnlyLocked =>
      'Esta versión está bloqueada. Puedes copiarla como versión propia.';

  @override
  String get versionReadOnlyLeaders =>
      'Solo los responsables cambian esta versión. Puedes copiarla como versión propia.';

  @override
  String get versionKey => 'Tonalidad';

  @override
  String get versionKeyFromSong => 'como la canción';

  @override
  String get versionTempo => 'Tempo (BPM)';

  @override
  String get versionTimeSignature => 'Compás';

  @override
  String get versionStyle => 'Ritmo / estilo';

  @override
  String get versionStyleHint => 'p. ej. swing, half-time';

  @override
  String get versionNotes => 'Indicaciones';

  @override
  String get versionEmptyMeansSong =>
      'Lo que quede vacío se toma de la canción.';

  @override
  String get versionOwnText => 'Texto propio';

  @override
  String get versionOwnTextHint =>
      'Solo hace falta si la letra o los acordes son realmente distintos.';

  @override
  String get versionOwnTextRemove => '¿Usar el texto de la canción?';

  @override
  String get versionOwnTextRemoveBody =>
      'Se quitará el texto propio de esta versión.';

  @override
  String get versionOwnNotes => 'Esta versión tiene su propia partitura.';

  @override
  String get versionOwnNotesRemove => 'Usar la partitura de la canción';

  @override
  String get sequenceTitle => 'Orden de las partes';

  @override
  String get sequenceAsWritten => 'como está escrito';

  @override
  String get sequenceAdd => 'Añadir parte';

  @override
  String get sequenceReset => 'Como está escrito';

  @override
  String get sequenceArrange => 'Fijar el orden';

  @override
  String sequenceRepeat(int count) {
    return '$count×';
  }

  @override
  String sequenceBars(int from, int to) {
    return 'Compases $from–$to';
  }

  @override
  String get sequenceBarsFrom => 'desde el compás';

  @override
  String get sequenceBarsTo => 'hasta el compás';

  @override
  String get sequenceLabel => 'Nombre de la parte';

  @override
  String get sequenceMore => 'Más veces';

  @override
  String get sequenceLess => 'Menos veces';

  @override
  String get sequenceRemove => 'Quitar';

  @override
  String get sequenceWholeSong => 'Toda la canción';

  @override
  String get sequenceOutdated =>
      'El texto o la partitura se han sustituido desde que se creó este orden. Por eso no se aplica: revísalo.';

  @override
  String get sequenceConfirm => 'El orden sigue siendo correcto';

  @override
  String get songEditOriginal => 'Editar el original';

  @override
  String get notationEditCreatesVersion =>
      'La partitura original no cambia. Tu cambio se guarda como versión propia.';

  @override
  String get notationEditedVersionName => 'Partitura editada';

  @override
  String get attachmentShare => 'Compartir';

  @override
  String get attachmentKindScore => 'Partitura original';

  @override
  String get songExportOriginalScore => 'Compartir la partitura original';

  @override
  String get songReplaceScore => 'Sustituir la partitura original';

  @override
  String get songReplaceScoreDone => 'Partitura sustituida.';

  @override
  String songShowsVersion(String name) {
    return 'Versión: $name';
  }

  @override
  String get syncNeedsDecision => 'Revísalo';

  @override
  String get zentraleTitle => 'Servidores';

  @override
  String get zentraleIntroTitle => 'Junto con tu grupo';

  @override
  String get zentraleIntroBody =>
      'Las canciones, versiones y setlists están en el servidor de tu grupo y se pueden usar sin conexión. Sin servidor, la aplicación funciona como siempre, solo en este dispositivo.';

  @override
  String get zentraleConnect => 'Conectar';

  @override
  String get zentraleAdd => 'Añadir servidor';

  @override
  String get zentraleLinkOrAddress => 'Enlace de invitación o dirección';

  @override
  String get zentraleLinkHint => 'https://…';

  @override
  String get zentraleScan => 'Escanear código QR';

  @override
  String get zentraleNext => 'Continuar';

  @override
  String get zentraleBadAddress =>
      'No es un enlace de invitación ni una dirección válida. Fuera de tu red doméstica solo funciona https.';

  @override
  String get zentraleNotFound =>
      'En esta dirección no responde ningún servidor de Songvelope.';

  @override
  String get zentraleOffline =>
      'Sin conexión. Comprueba la dirección y la red.';

  @override
  String get zentraleNeedsSetup =>
      'Este servidor aún no está configurado. Abre la página de configuración en el navegador.';

  @override
  String inviteJoins(String name) {
    return 'Tienes una invitación: $name';
  }

  @override
  String inviteFounds(String name) {
    return 'Con esta invitación fundas $name.';
  }

  @override
  String get inviteInvalid =>
      'Esta invitación ya no es válida. Pide un enlace nuevo.';

  @override
  String get accountHave => 'Tengo una cuenta';

  @override
  String get accountNew => 'Es mi primera vez';

  @override
  String accountOn(String server) {
    return 'Cuenta en $server';
  }

  @override
  String get accountEmail => 'Correo electrónico';

  @override
  String get accountPassword => 'Contraseña';

  @override
  String get accountPasswordHint => 'al menos 8 caracteres';

  @override
  String get accountFirstName => 'Nombre';

  @override
  String get accountLastName => 'Apellidos';

  @override
  String get accountSignIn => 'Iniciar sesión';

  @override
  String get accountSignUp => 'Crear cuenta';

  @override
  String get accountForgot => '¿Has olvidado la contraseña?';

  @override
  String get accountForgotSent =>
      'Si la cuenta existe, te hemos enviado un correo.';

  @override
  String get accountWrong => 'El correo o la contraseña no son correctos.';

  @override
  String get accountExists =>
      'Ya hay una cuenta con este correo. Inicia sesión.';

  @override
  String get accountInviteNeeded =>
      'En este servidor hace falta una invitación.';

  @override
  String get accountInvalid => 'Revisa tus datos.';

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String get syncRunning => 'Sincronizando…';

  @override
  String get syncOk => 'Al día';

  @override
  String syncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios pendientes',
      one: '1 cambio pendiente',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline =>
      'No disponible: todo se puede seguir usando sin conexión';

  @override
  String get syncSignedOut => 'Inicia sesión de nuevo';

  @override
  String get syncAppOutdated =>
      'Este servidor necesita una aplicación más reciente. Tus cambios quedan guardados.';

  @override
  String get syncError => 'La sincronización ha fallado';

  @override
  String get zentraleRename => 'Cambiar nombre';

  @override
  String get zentraleMoveUp => 'Subir';

  @override
  String get zentraleSignOut => 'Cerrar sesión';

  @override
  String get zentraleRemove => 'Quitar de este dispositivo';

  @override
  String zentraleRemoveTitle(String name) {
    return '¿Quitar $name?';
  }

  @override
  String get zentraleRemoveBody =>
      'Se cerrará tu sesión y todas las canciones, versiones y setlists de este servidor se borrarán de este dispositivo. En el servidor se conserva todo.';

  @override
  String get zentraleRemoveUnsent => 'Aún sin enviar; se perderá:';

  @override
  String get groupCreate => 'Nuevo grupo';

  @override
  String get groupName => 'Nombre del grupo';

  @override
  String get groupKind => 'Tipo';

  @override
  String get groupKindBand => 'Banda';

  @override
  String get groupKindChoir => 'Coro';

  @override
  String get groupKindOrchestra => 'Orquesta';

  @override
  String get groupKindClub => 'Asociación';

  @override
  String get groupKindSchool => 'Escuela de música';

  @override
  String get groupKindOther => 'Otro';

  @override
  String get groupMembers => 'Miembros';

  @override
  String get groupSettings => 'Ajustes';

  @override
  String get groupVersionPolicy => 'Quién puede cambiar las versiones nuevas';

  @override
  String get groupInvite => 'Invitar';

  @override
  String groupInviteBody(String group) {
    return 'Quien abra este enlace se une a $group.';
  }

  @override
  String get groupInviteCopied => 'Enlace copiado.';

  @override
  String get copyLink => 'Copiar enlace';

  @override
  String get groupLeave => 'Salir del grupo';

  @override
  String get groupRemoveMember => 'Quitar del grupo';

  @override
  String get roleLeader => 'Responsable';

  @override
  String get rolePlanner => 'Planificación (setlists)';

  @override
  String get roleMember => 'Miembro';

  @override
  String get roleAdmin => 'Administración';

  @override
  String get roleLibrarian => 'Biblioteca (canciones)';

  @override
  String get roleChange => 'Cambiar rol';

  @override
  String get organizationPeople => 'Personas y roles';

  @override
  String get organizationCreate => 'Fundar una organización';

  @override
  String get organizationName => 'Nombre (asociación, banda, escuela…)';

  @override
  String get organizationRights =>
      'La responsabilidad de tener permiso para usar las partituras y las letras es tuya o de tu organización.';

  @override
  String organizationStorage(String used, String limit) {
    return 'Espacio: $used de $limit';
  }

  @override
  String get needsOnline => 'Para esto necesitas conexión con el servidor.';

  @override
  String get actionRefused => 'Esto no está permitido aquí.';

  @override
  String get lastLeader => 'Tiene que quedar al menos una persona responsable.';

  @override
  String get shareTitle => '¿Para quién?';

  @override
  String get shareWithGroup => 'Dar a un grupo';

  @override
  String get shareChange => 'Elegir grupos';

  @override
  String get shareAllGroups => 'Todos los grupos';

  @override
  String get shareNone =>
      'Ningún grupo: solo la administración y la biblioteca ven la canción.';

  @override
  String get shareHint =>
      'Las partituras, los PDF y las imágenes van incluidos. Tu voz, tus anotaciones y tus versiones propias se quedan contigo.';

  @override
  String get shareDone => 'Se enviará en cuanto el servidor esté disponible.';

  @override
  String get shareNoRight =>
      'Pueden añadir canciones los responsables, la biblioteca y la administración.';

  @override
  String get copyToPersonal => 'Copiar a mi biblioteca';

  @override
  String get filterAll => 'Todo';

  @override
  String get filterPersonal => 'Mías';

  @override
  String get conflictTitle => 'Dos cambios';

  @override
  String get conflictBody =>
      'Esto se ha cambiado de forma distinta aquí y en el servidor. ¿Cuál debe valer?';

  @override
  String get conflictMine => 'La mía';

  @override
  String get conflictTheirs => 'La del servidor';

  @override
  String get conflictApply => 'Aplicar';

  @override
  String get conflictEmpty => '(vacío)';

  @override
  String get conflictOwnScore => 'Partitura propia';

  @override
  String conflictSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas',
      one: '1 entrada',
    );
    return '$_temp0';
  }

  @override
  String get fieldText => 'Letra y acordes';

  @override
  String get fieldGigDate => 'Fecha';

  @override
  String get fieldVenue => 'Lugar';

  @override
  String get fieldItems => 'Orden';

  @override
  String noticeVersionKept(String name) {
    return 'No se pudo enviar «$name» porque, entretanto, la versión se ha bloqueado o cambiado. Tu cambio es ahora una versión propia.';
  }

  @override
  String noticeSongKept(String name) {
    return 'No puedes cambiar «$name». Tu cambio es ahora una versión propia.';
  }

  @override
  String noticeSetKept(String name) {
    return '«$name» se ha eliminado o no puedes cambiarla. Tu cambio es ahora una setlist propia.';
  }

  @override
  String noticeDeletionUndone(String name) {
    return '«$name» no se ha eliminado: alguien lo ha cambiado entretanto.';
  }

  @override
  String noticeDeletionRefused(String name) {
    return 'No puedes eliminar «$name».';
  }

  @override
  String noticeSongWithdrawn(String name) {
    return '«$name» ya no está compartida contigo. Tu último cambio no se ha enviado.';
  }

  @override
  String get dismiss => 'Entendido';

  @override
  String get problemStorage => 'El espacio de la organización está lleno.';

  @override
  String get problemTooLarge => 'El archivo ocupa más de 10 MB.';

  @override
  String get problemType => 'El servidor no acepta este tipo de archivo.';

  @override
  String problemOther(String code) {
    return 'El servidor no lo ha aceptado ($code).';
  }

  @override
  String get historyTitle => 'Historial';

  @override
  String get historyEmpty => 'Aún no hay historial.';

  @override
  String historyBy(String when, String who) {
    return '$when · $who';
  }

  @override
  String get historyRestore => 'Restaurar este estado';

  @override
  String get historyRestored => 'Restaurado.';

  @override
  String get historyNow => 'Ahora';

  @override
  String get setlistFor => '¿Para qué grupo?';

  @override
  String get setlistPersonal => 'Solo para mí';

  @override
  String get setlistItemEdit => 'Ver y editar';

  @override
  String get setlistNotShared => 'No compartida contigo';

  @override
  String get setlistDate => 'Vincular a un evento';

  @override
  String get close => 'Cerrar';

  @override
  String get myVoiceTitle => 'Mi voz';

  @override
  String get myVoiceHint =>
      'Así la partitura se abre directamente con tu línea. Esto se queda en este dispositivo.';

  @override
  String get myVoiceVocal => 'Canto';

  @override
  String get myVoiceVocalHint => 'p. ej. Contralto 2, Tenor, Bajo 1';

  @override
  String get myVoiceInstrument => 'Toco';

  @override
  String get myVoiceInstrumentHint => 'p. ej. Clarinete en la, Violín 2';

  @override
  String get myVoicePreferred => 'Mostrar primero';

  @override
  String myVoiceShown(String part) {
    return 'Tu voz: $part';
  }

  @override
  String myVoiceShared(String part) {
    return 'Tu voz está en: $part';
  }

  @override
  String myVoiceNear(String wish, String part) {
    return 'Lo más cercano a «$wish»: $part';
  }

  @override
  String myVoiceAsk(String wish) {
    return '¿Cuál es tu voz ($wish)?';
  }

  @override
  String myVoiceNone(String wish) {
    return '«$wish» no aparece aquí: se muestran todas las voces.';
  }

  @override
  String get fieldName => 'Nombre';

  @override
  String get legalImprint => 'Aviso legal';

  @override
  String get legalPrivacy => 'Privacidad';

  @override
  String get navHome => 'Inicio';

  @override
  String get navSets => 'Setlists';

  @override
  String get navGroups => 'Grupos';

  @override
  String get a11yBackHome => 'Volver al inicio';

  @override
  String get menuMore => 'Más acciones';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryScope => 'Biblioteca de';

  @override
  String get filterTitle => 'Filtro';

  @override
  String get homeBrand => 'Songvelope';

  @override
  String get homeCurrentSet => 'Setlist actual';

  @override
  String get homeNoSet => 'Crea tu primera setlist.';

  @override
  String get homeRecent => 'Abiertas hace poco';

  @override
  String get homeAllSongs => 'Todas';

  @override
  String get homeRecentEmpty => 'Las canciones que abras aparecerán aquí.';

  @override
  String get homeLibraryHint => 'Gestionar canciones';

  @override
  String get homeSetsHint => 'Organizar setlists';

  @override
  String get homePracticeHint => 'Ensayar canciones';

  @override
  String get homeGroupsHint => 'Ordenar y planificar';

  @override
  String get songOpen => 'Abrir';

  @override
  String get songTools => 'Vista y tonalidad';

  @override
  String get songDuration => 'Duración';

  @override
  String get songAddToSet => 'Añadir a una setlist';

  @override
  String songAddedToSet(String name) {
    return 'Añadida a «$name».';
  }

  @override
  String get favoriteAdd => 'Añadir a favoritas';

  @override
  String get favoriteRemove => 'Quitar de favoritas';

  @override
  String get importClipboard => 'Del portapapeles';

  @override
  String get importClipboardHint => 'Pegar texto copiado o ChordPro';

  @override
  String get importClipboardEmpty => 'No hay texto en el portapapeles.';

  @override
  String get importNewHint => 'Hoja en blanco para letra y acordes';

  @override
  String get importPdfNote =>
      'Un PDF se convierte en una canción con sus páginas en una pestaña. Si contiene letra con acordes, la aplicación la lee en el dispositivo. El audio se añade en la canción, en «Archivos». Si vienes de forScore, elige la lista CSV exportada y las setlists (4SS) junto con los PDF.';

  @override
  String get setlistsSearch => 'Buscar setlists…';

  @override
  String get setlistsComing => 'Próximas';

  @override
  String get setlistsPast => 'Pasadas';

  @override
  String get setlistsNoResults => 'Ninguna setlist coincide.';

  @override
  String setlistLength(String time) {
    return 'Duración total: $time';
  }

  @override
  String get setlistMove => 'Arrastra para mover';

  @override
  String get stageToggleList => 'Mostrar u ocultar la setlist';

  @override
  String get practiceList => 'Lista de práctica';

  @override
  String get practiceMyList => 'Mi lista de práctica';

  @override
  String get practiceListEmpty =>
      'Aún vacía. Añade canciones que quieras practicar.';

  @override
  String get practiceListAdd => 'Añadir a la lista de práctica';

  @override
  String get practiceListRemove => 'Quitar de la lista de práctica';

  @override
  String get practiceListAdded => 'Está en tu lista de práctica.';

  @override
  String get practiceListRemoved => 'Quitada de la lista de práctica.';

  @override
  String get practiceAddSongs => 'Añadir títulos de la biblioteca';

  @override
  String get practiceStart => 'Practicar';

  @override
  String get practiceContinue => 'Continuar';

  @override
  String practiceLast(String date, String time) {
    return 'Última vez: $date, $time';
  }

  @override
  String get practiceTools => 'Herramientas';

  @override
  String get practiceFree => 'Práctica libre';

  @override
  String get groupsPlanning => 'Planificación';

  @override
  String get groupManage => 'Administrar';

  @override
  String get groupInLibrary => 'En la biblioteca';

  @override
  String groupMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miembros',
      one: '1 miembro',
    );
    return '$_temp0';
  }

  @override
  String get inviteAccept => 'Aceptar invitación';

  @override
  String get inviteLinkHint => 'Enlace de invitación';

  @override
  String get inviteJoin => 'Unirse';

  @override
  String syncLast(String server, String time) {
    return '$server · última vez $time';
  }

  @override
  String get settingsAppearanceHint =>
      'Claro u oscuro, idioma, tamaño de letra';

  @override
  String get settingsMusic => 'Música';

  @override
  String get settingsMusicHint =>
      'Mi voz, nombres de las notas, sonido del canto';

  @override
  String get settingsServers => 'Cuentas y servidores';

  @override
  String get settingsServersHint =>
      'Conexión, inicio de sesión, sincronización';

  @override
  String get settingsBackup => 'Copia y exportación';

  @override
  String get settingsBackupHint => 'Copias, WebDAV, archivos sin conexión';

  @override
  String get settingsAbout => 'Acerca de la aplicación';

  @override
  String get settingsAboutHint => 'Versión, licencias, información legal';

  @override
  String get importAiSent => 'Se envía a tu servicio de IA';

  @override
  String get settingsAiUse => 'Importar desde foto y PDF';

  @override
  String get practiceTime => 'Tiempo de práctica';

  @override
  String get songNoPeople => 'Sin artista indicado';

  @override
  String get accountDelete => 'Eliminar cuenta';

  @override
  String get accountDeleteAndClose => 'Cerrar y eliminar la cuenta';

  @override
  String get accountDeleteGone =>
      'Tu cuenta en este servidor se eliminará definitivamente: nombre, correo electrónico, contraseña y tus pertenencias a grupos. No se puede deshacer.';

  @override
  String get accountDeleteStays =>
      'Las canciones, versiones y setlists que has compartido con grupos se quedan allí, pero sin tu nombre. Lo que deba desaparecer, elimínalo antes.';

  @override
  String get accountDeleteUnsent =>
      'Aún sin enviar y, después, solo en este dispositivo:';

  @override
  String get accountDeleteKeep => 'Conservar los datos en este dispositivo';

  @override
  String get accountDeleteKeepOn =>
      'Todo se puede seguir usando en este dispositivo, pero ya no se sincroniza. Con una cuenta nueva en este servidor se sustituye; tus canciones propias se conservan también entonces.';

  @override
  String get accountDeleteKeepOff =>
      'Las canciones, versiones y setlists de este servidor se borran también de este dispositivo. Tus canciones propias se conservan.';

  @override
  String get accountDeletePasswordHint =>
      'Por seguridad: la contraseña de esta cuenta';

  @override
  String get accountDeleteNeedsPassword => 'Escribe tu contraseña.';

  @override
  String get accountDeleteWrong =>
      'La contraseña no es correcta. No se ha eliminado nada.';

  @override
  String get accountDeleteConfirm =>
      'La cuenta se eliminará de inmediato y definitivamente.';

  @override
  String get accountDeleteOnlyAdmin =>
      'Eres la única persona que administra una organización. Cede antes la administración o cierra la organización junto con tu cuenta.';

  @override
  String get accountDeleteAlone => 'No hay nadie más que tú.';

  @override
  String accountDeleteOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hay otras $count personas.',
      one: 'Hay otra persona.',
    );
    return '$_temp0';
  }

  @override
  String get accountDeleteNameAdmin =>
      'Nombrar a otra persona para administrar';

  @override
  String accountDeleteCloseBody(String names) {
    return '$names se cerrará para todos: los grupos, canciones, versiones y setlists desaparecen para todos los miembros y se eliminan definitivamente a los 30 días. Tu cuenta se elimina de inmediato.';
  }

  @override
  String get accountDeleted => 'Tu cuenta se ha eliminado.';

  @override
  String get syncAccountDeleted =>
      'Cuenta eliminada: los datos solo están en este dispositivo';

  @override
  String get settingsSecurityHint =>
      'Bloqueo de la aplicación, eliminar cuenta';

  @override
  String get unsavedTitle => '¿Descartar los cambios?';

  @override
  String get unsavedBody => 'Lo que has cambiado aquí aún no está guardado.';

  @override
  String get unsavedDiscard => 'Descartar';

  @override
  String get unsavedStay => 'Seguir editando';

  @override
  String get stageScrollSpeed => 'Velocidad';

  @override
  String get stageScrollTimed => 'Duración';

  @override
  String get setlistsArchive => 'Archivo';

  @override
  String get setlistArchived => 'Archivada';

  @override
  String get setlistPinned => 'Fijada';

  @override
  String get setlistPin => 'Fijar';

  @override
  String get setlistUnpin => 'Dejar de fijar';

  @override
  String get setlistArchive => 'Archivar';

  @override
  String get setlistUnarchive => 'Sacar del archivo';

  @override
  String setlistArchivedNote(String name) {
    return '«$name» está en el archivo.';
  }

  @override
  String setlistArchivedGroupNote(String name) {
    return '«$name» está en el archivo para todo el grupo.';
  }

  @override
  String get setlistBreak => 'Pausa';

  @override
  String get setlistTalk => 'Presentación';

  @override
  String get setlistAddBreak => 'Pausa o presentación';

  @override
  String get setlistBreakName => 'Nombre';

  @override
  String get setlistBreakMinutes => 'Duración en minutos';

  @override
  String get setlistBreakBadLength => 'Minutos, por ejemplo 15 o 1:30';

  @override
  String get setlistBreakNote => 'Texto o nota';

  @override
  String get setlistBreakAfter => 'Pausa o presentación después';

  @override
  String get setlistMoveUp => 'Subir';

  @override
  String get setlistMoveDown => 'Bajar';

  @override
  String get setlistRemoveEntry => 'Quitar entrada';

  @override
  String get setlistBreakEdit => 'Editar';

  @override
  String get practiceTargetTempo => 'Tempo objetivo';

  @override
  String practiceTempoUsual(int bpm) {
    return 'Déjalo vacío para usar el tempo de la canción ($bpm BPM)';
  }

  @override
  String get practiceTempoNone => 'La canción no tiene tempo.';

  @override
  String practiceTempoRange(int min, int max) {
    return 'Entre $min y $max BPM, por favor';
  }

  @override
  String get importFiles => 'Elegir archivos';

  @override
  String get importFilesHint =>
      'ChordPro, texto con acordes, OpenSong, OnSong, MusicXML, Guitar Pro, PDF, imágenes y ZIP';

  @override
  String get importQueue => 'Importación';

  @override
  String get importQueueClear => 'Vaciar lista';

  @override
  String importQueueProgress(int done, int total) {
    return '$done de $total archivos';
  }

  @override
  String importQueueDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos importados',
      one: '1 archivo importado',
    );
    return '$_temp0';
  }

  @override
  String importQueueFailed(int done, int failed) {
    return '$done importados, $failed no';
  }

  @override
  String get importWaiting => 'En espera';

  @override
  String get importRunning => 'Leyendo…';

  @override
  String get importDone => 'Importado';

  @override
  String get importUnreadable => 'No se pudo abrir el archivo.';

  @override
  String get importEmpty => 'El archivo está vacío.';

  @override
  String get importUnknownType =>
      'La aplicación no puede leer este tipo de archivo.';

  @override
  String get songTabPdf => 'PDF';

  @override
  String get songTabPictures => 'Imágenes';

  @override
  String get pdfFullScreen => 'Página completa';

  @override
  String get pdfNotHere =>
      'El archivo aún no está en este dispositivo. Llegará con la próxima sincronización.';

  @override
  String get pdfDamaged => 'No se puede mostrar este PDF.';

  @override
  String get inkStart => 'Anotar';

  @override
  String get inkDone => 'Listo';

  @override
  String get inkRed => 'Lápiz rojo';

  @override
  String get inkBlue => 'Lápiz azul';

  @override
  String get inkBlack => 'Lápiz negro';

  @override
  String get inkMarker => 'Marcador';

  @override
  String get inkEraser => 'Goma';

  @override
  String get inkClear => 'Borrar todas las anotaciones';

  @override
  String get inkClearBody =>
      'Tus anotaciones solo existen en este dispositivo.';

  @override
  String get songTabCombined => 'Combinada';

  @override
  String get viewTitle => 'Vista';

  @override
  String get viewSingGuitar => 'Canto + guitarra';

  @override
  String get viewSing => 'Canto';

  @override
  String get viewGuitar => 'Guitarra';

  @override
  String get viewAll => 'Todo';

  @override
  String get viewOwn => 'Selección propia';

  @override
  String get viewLayers => 'Capas';

  @override
  String get layerNotes => 'Partitura';

  @override
  String get layerText => 'Letra';

  @override
  String get layerChords => 'Acordes';

  @override
  String get layerTab => 'Tablatura';

  @override
  String get tabUnder => 'Tablatura bajo la partitura';

  @override
  String get tabUnderHint => 'Muestra la cuerda y el traste de cada nota';

  @override
  String get tabMelody => 'Melodía';

  @override
  String get tabGrips => 'Posiciones de acordes';

  @override
  String get tabRoots => 'Notas fundamentales';

  @override
  String tabOctave(String way, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n octavas',
      one: 'una octava',
    );
    String _temp1 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n octavas',
      one: 'una octava',
    );
    String _temp2 = intl.Intl.selectLogic(way, {
      'low': 'La tablatura suena $_temp0 por debajo de la partitura.',
      'other': 'La tablatura suena $_temp1 por encima de la partitura.',
    });
    return '$_temp2';
  }

  @override
  String get viewParts => 'Voces';

  @override
  String get viewCapo => 'Cejilla';

  @override
  String get viewCapoNone => 'Sin cejilla';

  @override
  String viewCapoFret(int fret, String shape) {
    return 'Traste $fret: posiciones como en $shape';
  }

  @override
  String viewCapoAt(int fret) {
    return 'Cejilla $fret';
  }

  @override
  String get viewReset => 'Como en «Así leo yo»';

  @override
  String get viewSize => 'Tamaño';

  @override
  String get missingChords => 'Esta partitura no tiene acordes.';

  @override
  String get missingText => 'Esta partitura no tiene letra.';

  @override
  String get missingTab => 'Esta canción no tiene tablatura.';

  @override
  String missingTextHere(String parts) {
    return 'La letra está en: $parts';
  }

  @override
  String get missingNotes => 'Esta canción no tiene partitura.';

  @override
  String get joinNow => 'Unir letra y partitura';

  @override
  String get joinAgain => 'Unir de nuevo';

  @override
  String get joinOutdated =>
      'La letra o la partitura han cambiado desde que se unieron.';

  @override
  String get joinRunning => 'Uniendo letra y partitura…';

  @override
  String get joinReady => 'Unidas.';

  @override
  String joinReview(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lugares',
      one: 'un lugar',
    );
    return 'Unidas. Revisa $_temp0.';
  }

  @override
  String get joinFailed =>
      'La letra y la partitura no encajan. No se ha cambiado nada.';

  @override
  String get joinVersionName => 'Combinada';

  @override
  String get joinTakeApart => 'Separar de nuevo';

  @override
  String get joinTakeApartTitle => '¿Separar la canción de nuevo?';

  @override
  String get joinTakeApartTwo =>
      'Volverán a ser dos canciones: la letra con acordes y la partitura, cada una con sus archivos. Se perderán tus correcciones en la vista combinada.';

  @override
  String get joinTakeApartOne =>
      'La vista combinada con tus correcciones desaparece. La letra y la partitura se quedan como están.';

  @override
  String get joinTakenApart => 'Separadas.';

  @override
  String get reviewTitle => 'Por revisar';

  @override
  String get reviewEmpty => 'Nada más que revisar';

  @override
  String get reviewEmptyBody =>
      'Aquí aparecen las canciones en las que la letra o los acordes no están colocados con seguridad sobre las notas.';

  @override
  String reviewBanner(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Revisa $n canciones',
      one: 'Revisa una canción',
    );
    return '$_temp0';
  }

  @override
  String reviewPlaces(int n, String why) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lugares',
      one: 'Un lugar',
    );
    return '$_temp0: $why';
  }

  @override
  String get whyCount => 'Aquí las sílabas y las notas no cuadran con claridad';

  @override
  String get whyBetween => 'El acorde está en mitad de una sílaba';

  @override
  String get whyHeld => 'El acorde cae en una nota mantenida o en un silencio';

  @override
  String get whyVerses => 'Aquí las estrofas tienen acordes distintos';

  @override
  String get whyWords =>
      'Aquí las palabras de la letra y de la partitura son distintas';

  @override
  String get whyKey =>
      'La tonalidad de la letra y de la partitura no está clara';

  @override
  String get whyPart => 'No está claro qué voz canta la melodía';

  @override
  String whyNoNotes(String text) {
    return 'No hay notas para esta parte de la letra: «$text»';
  }

  @override
  String get whyLanguage =>
      'No se reconoce el idioma; se han separado las sílabas como en inglés';

  @override
  String get pairsTitle => 'Unir canciones que encajan';

  @override
  String get pairsHint =>
      'Una letra con acordes y una partitura de la misma obra se convierten en una sola canción. Los dos archivos no cambian y puedes separar cada canción de nuevo.';

  @override
  String get pairsNone => 'No se han encontrado canciones que encajen';

  @override
  String get pairsNoneBody => 'Se buscan títulos y nombres de archivo iguales.';

  @override
  String get pairsSure => 'Van juntas';

  @override
  String get pairsUnsure => 'Decide tú';

  @override
  String get pairsBoth => 'Letra y partitura en la misma canción';

  @override
  String pairsTextNotes(String text, String notes) {
    return 'Letra: $text · Partitura: $notes';
  }

  @override
  String pairsJoin(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Unir $n canciones',
      one: 'Unir una canción',
      zero: 'Unir',
    );
    return '$_temp0';
  }

  @override
  String pairsProgress(int done, int all) {
    return '$done de $all unidas';
  }

  @override
  String pairsDone(int ready, int review, int failed) {
    return '$ready listas, $review por revisar, $failed no encajan';
  }

  @override
  String get readTitle => 'Así leo yo';

  @override
  String get readHint =>
      'Así las canciones se abren directamente como te conviene. Puedes cambiarlo en cada canción. Se queda en este dispositivo.';

  @override
  String get readNone => 'Sin definir';

  @override
  String get scoreTextTitle => 'Letra y acordes';

  @override
  String get scoreTextEdit => 'Editar letra y acordes';

  @override
  String get scoreTextHint => 'Toca una nota, una sílaba o un acorde.';

  @override
  String get scoreTextSyllable => 'Sílaba';

  @override
  String get scoreTextSyllableHint => 'El guion separa: can-tar';

  @override
  String get scoreTextChord => 'Acorde';

  @override
  String get scoreTextChordBad =>
      'Esto no es un acorde, como por ejemplo G, F#m7 o C/E.';

  @override
  String scoreTextVerse(int n) {
    return 'Estrofa $n';
  }

  @override
  String get scoreTextEarlier => 'Una nota antes';

  @override
  String get scoreTextLater => 'Una nota después';

  @override
  String get scoreTextSplit => 'Separar';

  @override
  String get scoreTextJoin => 'Unir con la siguiente';

  @override
  String get scoreTextLonger => 'Mantener más tiempo';

  @override
  String get scoreTextOk => 'Está bien así';

  @override
  String get scoreTextAllOk => 'Todo está bien';

  @override
  String get scoreTextNextPlace => 'Siguiente lugar';

  @override
  String get scoreTextUndo => 'Deshacer';

  @override
  String get scoreTextRedo => 'Rehacer';

  @override
  String get scoreTextNoRoom => 'En esta frase ya no queda sitio.';

  @override
  String scoreTextPlaces(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lugares pendientes',
      one: 'Un lugar pendiente',
      zero: 'Nada pendiente',
    );
    return '$_temp0';
  }

  @override
  String get scoreTextSings => '¿Qué voz canta?';

  @override
  String get scoreTextSaved => 'Guardado.';

  @override
  String scoreTextBar(int n) {
    return 'Compás $n';
  }

  @override
  String get scoreTextNewVerse => 'Otra estrofa';

  @override
  String notesInKey(String key) {
    return 'La partitura está en $key.';
  }

  @override
  String get notesMatchKey => 'Igualar';

  @override
  String get sectionChorus => 'Estribillo';

  @override
  String get sectionBridge => 'Puente';

  @override
  String get importJoinHint =>
      'Letras con acordes y partituras de la misma obra';

  @override
  String get stageShow => 'Qué se muestra';

  @override
  String get stageShowText => 'Letra y acordes';

  @override
  String get stagePageNext => 'Pasar página';

  @override
  String get stagePageBack => 'Página anterior';

  @override
  String get stageHalfPages => 'Medias páginas';

  @override
  String get stageTwoPages => 'Dos páginas';

  @override
  String get stageLightPages => 'Negro sobre blanco';

  @override
  String get stageDarkPages => 'Blanco sobre negro';

  @override
  String runSheetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String runSheetRuntime(String time) {
    return 'Duración $time';
  }

  @override
  String runSheetChangeover(String time) {
    return 'Cambio $time';
  }

  @override
  String get runSheetCue => 'Inicio';

  @override
  String get runSheetTitle => 'Título';

  @override
  String get runSheetKey => 'Tonalidad';

  @override
  String get runSheetLength => 'Duración';

  @override
  String get runSheetKeyJump =>
      'Gran salto de tonalidad hasta la canción siguiente';

  @override
  String get viewPrint => 'Imprimir o compartir como PDF';

  @override
  String get viewPrintFailed => 'No se pudo crear el PDF.';

  @override
  String get exportCombined => 'MusicXML con letra y acordes';

  @override
  String noticeDateKept(String name) {
    return 'El grupo ya no tiene acceso a «$name». Tu versión es ahora un evento propio en este dispositivo.';
  }

  @override
  String get dateFor => '¿Para quién?';

  @override
  String get dateOnlyMe => 'Solo para mí';

  @override
  String get dateGiveGroup => 'Dar a un grupo';

  @override
  String get replyUnknown => 'Antiguo miembro';

  @override
  String get replyNoteAdd => 'Añadir un comentario';

  @override
  String get replyNote => 'Comentario, por ejemplo «llego más tarde»';

  @override
  String get replyOpen => 'Sin respuesta todavía';

  @override
  String get pollClosed => 'Cerrada';

  @override
  String get pollClose => 'Cerrar la encuesta';

  @override
  String get pollReopen => 'Volver a abrir la encuesta';

  @override
  String get pollMakeDate => 'Convertir en evento';

  @override
  String get fieldStart => 'Inicio';

  @override
  String get fieldEnd => 'Fin';

  @override
  String get fieldTasks => 'Canciones y tareas';

  @override
  String get fieldOptions => 'Fechas propuestas';

  @override
  String get yes => 'Sí';

  @override
  String get setlistTemplate => 'Plantilla';

  @override
  String get setlistTemplates => 'Plantillas';

  @override
  String get setlistMakeTemplate => 'Usar como plantilla';

  @override
  String get setlistNoTemplate => 'Ya no es plantilla';

  @override
  String get setlistDuplicate => 'Duplicar';

  @override
  String setlistCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String get setlistEmptyNew => 'Setlist vacía';

  @override
  String get setlistFromTemplate => '¿Con qué empezar?';

  @override
  String setlistDateOpen(String title) {
    return 'Evento: $title';
  }

  @override
  String get setlistDateNone => 'Sin evento';

  @override
  String get setlistNoDates => 'Aún no hay eventos para esto.';

  @override
  String get trashTitle => 'Papelera';

  @override
  String get trashEmpty => 'La papelera está vacía';

  @override
  String get trashHint =>
      'Lo eliminado se queda aquí 30 días y se puede recuperar. Para eso necesitas el mismo permiso que para eliminar.';

  @override
  String get trashRestore => 'Restaurar';

  @override
  String trashRestored(String name) {
    return '«$name» está de vuelta.';
  }

  @override
  String trashDeletedAt(String date) {
    return 'eliminado el $date';
  }

  @override
  String get trashAgain => 'Otra vez';

  @override
  String get trashSong => 'Canción';

  @override
  String get trashSet => 'Setlist';

  @override
  String get trashFile => 'Archivo';

  @override
  String get trashVersion => 'Versión';

  @override
  String get trashPoll => 'Encuesta';

  @override
  String get trashRehearsal => 'Ensayo';

  @override
  String get trashDate => 'Evento';

  @override
  String duplicateSame(String title) {
    return 'Este archivo ya está: «$title»';
  }

  @override
  String duplicateTitle(String title) {
    return 'Ya hay una canción con este título: «$title»';
  }

  @override
  String get duplicateKeep => 'Conservar ambas';

  @override
  String get duplicateReplace => 'Sustituir';

  @override
  String get duplicateSkip => 'Omitir';

  @override
  String get duplicateSkipped => 'Omitida; se conserva la canción existente';

  @override
  String duplicatesAll(int n) {
    return '$n canciones ya están. Para todas:';
  }

  @override
  String get duplicateBefore => 'Antes de sustituir';

  @override
  String get filterKey => 'Tonalidad';

  @override
  String get filterTempo => 'Tempo';

  @override
  String get filterFormat => 'Formato';

  @override
  String get filterAny => 'Cualquiera';

  @override
  String filterTempoTo(int bpm) {
    return 'hasta $bpm BPM';
  }

  @override
  String filterTempoFrom(int bpm) {
    return 'desde $bpm BPM';
  }

  @override
  String get selectSongs => 'Seleccionar varias';

  @override
  String selectedSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones seleccionadas',
      one: 'Una canción seleccionada',
      zero: 'Ninguna canción seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Todas';

  @override
  String get selectEnd => 'Terminar la selección';

  @override
  String songsAddedToSet(int n, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones añadidas',
      one: 'Una canción añadida',
    );
    return '$_temp0 a «$name»';
  }

  @override
  String shareLeftOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Se han omitido $n canciones',
      one: 'Se ha omitido una canción',
    );
    return '$_temp0: no puedes compartirlas o pertenecen a otra organización.';
  }

  @override
  String get helpTitle => 'Ayuda';

  @override
  String get helpStart => 'Primeros pasos';

  @override
  String get helpStart1 =>
      'Canciones → Más: elige archivos, muchos a la vez si quieres. MusicXML trae partituras; ChordPro, letra con acordes; PDF, páginas acabadas.';

  @override
  String get helpStart2 =>
      'Una canción se abre con un toque. Una pulsación larga muestra lo que puedes hacer con ella.';

  @override
  String get helpStart3 =>
      'En Setlists reúnes canciones para un concierto; en Práctica, tu lista de práctica.';

  @override
  String get helpViews => 'Vistas: cada cual ve lo que necesita';

  @override
  String get helpViews1 =>
      '«ChordPro» muestra la letra con acordes; «Partitura», las notas con letra; «Combinada», todo junto.';

  @override
  String get helpViews2 =>
      'En «Combinada» toca arriba la vista: Canto + guitarra, Canto, Guitarra o Todo. Partitura, letra, acordes y tablatura se pueden ocultar por separado.';

  @override
  String get helpViews3 =>
      'En «Mi voz · Así leo yo» decides cómo se abren las canciones, por separado para cada grupo.';

  @override
  String get helpViews4 =>
      'En la canción, toca «Tonalidad» o «Cejilla». Ahí eliges también una versión o el original. La tonalidad y los pasos son lo mismo: si cambias una cosa, la otra la sigue, contando desde el original. La cejilla solo cambia las posiciones; el sonido es el mismo.';

  @override
  String get helpJoin => 'Unir letra y partitura';

  @override
  String get helpJoin1 =>
      'Si importas una letra con acordes y una partitura de la misma obra, se convierten en una sola canción. Las que ya tienes las encuentras en Canciones → menú → «Unir canciones que encajan».';

  @override
  String get helpJoin2 =>
      'Lo que no está seguro aparece en «Por revisar». Ahí mueves sílabas y acordes con las flechas; el resto de la frase se desplaza también.';

  @override
  String get helpJoin3 =>
      'Los originales se conservan. «Separar de nuevo» en el menú de la canción lo deshace todo.';

  @override
  String get helpInvite => 'Invitar a otras personas';

  @override
  String get helpInvite1 =>
      'Necesitas un servidor: Ajustes → «Conectar un servidor», y luego escribe la dirección o escanea el código QR. Después sus grupos aparecen abajo, en la sección «Grupos».';

  @override
  String get helpInvite2 =>
      'Abre el grupo → Administrar → Invitar. Comparte el enlace o enseña el código QR.';

  @override
  String get helpInvite3 =>
      'Las canciones se dan desde su menú → «Dar a un grupo», también varias a la vez. Una setlist «Solo para mí» también se puede dar más tarde a un grupo, desde su menú.';

  @override
  String get helpDates => 'Eventos y encuestas';

  @override
  String get helpDates1 =>
      'Los eventos, ensayos y encuestas están en Grupos → «Planificación». Al crearlos eliges para qué grupo son.';

  @override
  String get helpDates2 =>
      'Cada persona del grupo dice si va o no, y todos ven quién viene.';

  @override
  String get helpStage => 'En el escenario';

  @override
  String get helpStage1 =>
      'El icono de pantalla completa en la canción o «Tocar la setlist» en una setlist abre el escenario.';

  @override
  String get helpStage2 =>
      'Toca a la derecha para avanzar, a la izquierda para volver y en el centro para mostrar u ocultar los controles. Los pedales y las flechas del teclado también pasan página.';

  @override
  String get helpStage3 =>
      'Arriba cambias entre letra, partitura y PDF. Un PDF se puede pasar por medias páginas.';

  @override
  String get calendarBack => 'Un mes atrás';

  @override
  String get calendarNext => 'Un mes adelante';

  @override
  String get stageScrollStart => 'Desplazar el texto';

  @override
  String get calendarMonth => 'Mes';

  @override
  String get calendarTwoWeeks => '2 semanas';

  @override
  String get calendarWeek => 'Semana';

  @override
  String get boardTitle => 'Tablón';

  @override
  String get boardEmpty => 'Aún no hay avisos';

  @override
  String get boardEmptyLeader => 'Escribe al grupo lo que todos deben saber.';

  @override
  String get boardWrite => 'Escribir aviso';

  @override
  String get boardEdit => 'Editar aviso';

  @override
  String get boardText => 'Texto';

  @override
  String get boardPin => 'Fijar arriba';

  @override
  String get boardPinned => 'Fijado';

  @override
  String get boardMarkRead => 'Marcar como leído';

  @override
  String get boardIsRead => 'Leído';

  @override
  String get boardNew => 'Nuevo';

  @override
  String boardReadBy(int read, int all) {
    return 'Leído: $read de $all';
  }

  @override
  String boardReadNames(String names) {
    return 'Leído: $names';
  }

  @override
  String boardOpenNames(String names) {
    return 'Todavía no: $names';
  }

  @override
  String get boardDeleteTitle => '¿Eliminar el aviso?';

  @override
  String boardUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avisos nuevos',
      one: '1 aviso nuevo',
    );
    return '$_temp0';
  }

  @override
  String get trashPost => 'Aviso';

  @override
  String noticePostNotSent(String name, String text) {
    return 'Tu aviso «$name» no se ha enviado: $text';
  }

  @override
  String get groupNeedsUpdate =>
      'Para esto el servidor necesita la versión 0.1.5. Hasta entonces se queda en este dispositivo.';

  @override
  String get joinedGive => 'Dar la partitura combinada al grupo';

  @override
  String get joinedGiveShort => 'Dar al grupo';

  @override
  String get joinedGiveAgain => 'Dar al grupo el nuevo estado';

  @override
  String joinedGiven(String group) {
    return '«$group» tiene ahora la partitura combinada. El original se conserva.';
  }

  @override
  String get joinedFrom => 'Unida por el grupo';

  @override
  String get chooseGroup => '¿Qué grupo?';

  @override
  String get mediaAudio => 'Grabación';

  @override
  String get mediaLink => 'Enlace';

  @override
  String get mediaVideo => 'Vídeo';

  @override
  String get mediaScore => 'Partitura';

  @override
  String get mediaImage => 'Imagen';

  @override
  String get mediaMidi => 'MIDI';

  @override
  String get mediaPdf => 'PDF';

  @override
  String get mediaShare => 'Compartir con el grupo';

  @override
  String get mediaTakeBack => 'Dejar de compartir';

  @override
  String mediaShared(String group) {
    return 'Compartido con $group';
  }

  @override
  String get mediaOnlyHere => 'Solo en este dispositivo';

  @override
  String mediaBy(String name) {
    return 'de $name';
  }

  @override
  String mediaTooLarge(String size) {
    return 'Demasiado grande: $size. El máximo es 25 MB.';
  }

  @override
  String get mediaNoVideo =>
      'Los vídeos no se suben. Comparte un enlace en su lugar.';

  @override
  String get mediaWaiting => 'Se enviará con la próxima sincronización';

  @override
  String mediaUploading(int percent) {
    return 'Transfiriendo: $percent %';
  }

  @override
  String get mediaLoading => 'Cargando…';

  @override
  String get mediaDeleteTitle => '¿Eliminar para todos?';

  @override
  String mediaDeleteBody(String name) {
    return '«$name» desaparece para todos en el grupo.';
  }

  @override
  String get castTitle => 'Formación';

  @override
  String get castEmpty => 'Aún no hay nadie';

  @override
  String get castEdit => 'Editar formación';

  @override
  String get castPart => 'Toca o canta';

  @override
  String get castAway => 'Falta';

  @override
  String castMissing(String names) {
    return 'Faltan: $names';
  }

  @override
  String get castAddGuest => 'Añadir una persona invitada';

  @override
  String get castGuestName => 'Nombre';

  @override
  String get castAll => 'Añadir a todos';

  @override
  String get castNotIn => 'No participa';

  @override
  String get castSaidNo => 'ha dicho que no';

  @override
  String castFromEvent(String name) {
    return 'Como en el evento «$name»';
  }

  @override
  String get castUnknown => 'Ya no está en el grupo';

  @override
  String castCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String planMinutes(int count) {
    return '$count min';
  }

  @override
  String get planSetMinutes => 'Fijar duración';

  @override
  String get planNoMinutes => 'Sin tiempo';

  @override
  String planTotal(int count) {
    return '$count min en total';
  }

  @override
  String planEnds(String time) {
    return 'hasta las $time aprox.';
  }

  @override
  String get planNow => 'Ahora toca';

  @override
  String get planSetNow => 'Empezar con esta';

  @override
  String get planNext => 'Siguiente';

  @override
  String get planStop => 'Terminar';

  @override
  String planSince(String time) {
    return 'desde las $time';
  }

  @override
  String get planToPractice => 'Canciones a mi lista de práctica';

  @override
  String planPracticeAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones añadidas a la lista de práctica',
      one: '1 canción añadida a la lista de práctica',
      zero: 'Todas las canciones están ya en tu lista de práctica',
    );
    return '$_temp0';
  }

  @override
  String get planMoveUp => 'Subir';

  @override
  String get planMoveDown => 'Bajar';

  @override
  String get inkLayers => 'Capas';

  @override
  String get inkOwn => 'Mis trazos';

  @override
  String get inkGroup => 'Trazos de los responsables';

  @override
  String inkGroupOf(String group) {
    return 'Responsables: $group';
  }

  @override
  String inkForGroup(String group) {
    return 'Dibujar para $group';
  }

  @override
  String inkDrawingFor(String group) {
    return 'Todos en $group ven esto';
  }

  @override
  String inkGiveMine(String group) {
    return 'Dar mis trazos a $group';
  }

  @override
  String get inkGiven =>
      'Los trazos están ahora en el grupo. Los tuyos se conservan.';

  @override
  String get inkOtherParts =>
      'Los responsables dibujaron con otra selección de voces.';

  @override
  String get inkShowParts => 'Mostrar esas voces';

  @override
  String get inkNotGiven =>
      'Esta versión solo existe en tu dispositivo. Dala primero al grupo.';

  @override
  String get conflictCast => 'Formación';

  @override
  String get conflictPlan => 'Horario';

  @override
  String get settingsReminders => 'Recordatorios';

  @override
  String get settingsRemindersHint => 'Eventos, ensayos, respuestas pendientes';

  @override
  String get remindersOn => 'Recordatorios en este dispositivo';

  @override
  String get remindersHint =>
      'Los programa el propio dispositivo. Nada de esto va a un servidor.';

  @override
  String get remindersEvents => 'Antes de los eventos';

  @override
  String get remindersRehearsals => 'Antes de los ensayos';

  @override
  String get remindersReplies => 'Cuando aún falte mi respuesta';

  @override
  String get remindersRepliesHint =>
      'Tres días antes de eventos y ensayos; en las encuestas, a los dos días';

  @override
  String get remindersNever => 'No recordar';

  @override
  String remindersHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas antes',
      one: '1 hora antes',
    );
    return '$_temp0';
  }

  @override
  String remindersDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días antes',
      one: '1 día antes',
    );
    return '$_temp0';
  }

  @override
  String get remindersDenied =>
      'El dispositivo no permite notificaciones. Puedes cambiarlo en los ajustes del dispositivo.';

  @override
  String get remindersNotHere =>
      'Los recordatorios existen en la aplicación para iPhone, iPad, Mac y Android, no en el navegador. A cambio, puedes suscribirte al calendario.';

  @override
  String remindersPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hay $count recordatorios programados.',
      one: 'Hay 1 recordatorio programado.',
      zero: 'Ahora mismo no hay nada programado.',
    );
    return '$_temp0';
  }

  @override
  String get reminderReplyOpen => '¿Vas a ir? Aún falta tu respuesta.';

  @override
  String get reminderPollOpen => 'Encuesta: aún falta tu respuesta.';

  @override
  String get calendarSubscribe => 'Suscribirse en el calendario';

  @override
  String get calendarSubscribeBody =>
      'Con una dirección secreta, tu calendario muestra todos los eventos y ensayos de tus grupos y los mantiene al día.';

  @override
  String get calendarSecret =>
      'Quien conozca la dirección puede leer tus eventos. No la compartas. Puedes bloquearla o cambiarla cuando quieras.';

  @override
  String get calendarLinkCreate => 'Crear dirección';

  @override
  String get calendarLinkReplace => 'Dirección nueva, bloquear la antigua';

  @override
  String get calendarLinkRevoke => 'Bloquear dirección';

  @override
  String calendarLinkActive(String date) {
    return 'Creada el $date. Por seguridad, la dirección solo se muestra una vez.';
  }

  @override
  String get calendarLinkNone => 'Aún no hay dirección';

  @override
  String get calendarLinkOnce =>
      'Copia la dirección ahora. Después solo se puede sustituir.';

  @override
  String get calendarLinkOpen => 'Abrir en el calendario';

  @override
  String get calendarLinkRevoked => 'La dirección ya no es válida.';

  @override
  String get calendarExportHint => 'O una sola vez, como archivo:';

  @override
  String get calendarNoServer =>
      'Para esto necesitas una cuenta en un servidor.';

  @override
  String get liveTitle => 'Pasar página juntos';

  @override
  String liveLead(String group) {
    return 'Guiar a $group';
  }

  @override
  String get liveLeadHint =>
      'Todos en el grupo pueden seguirte en la canción y el lugar.';

  @override
  String liveLeading(String group) {
    return 'Guías a $group';
  }

  @override
  String get liveStopLeading => 'Dejar de guiar';

  @override
  String get liveOffline =>
      'Sin conexión. Los demás verán tu siguiente lugar en cuanto vuelva.';

  @override
  String liveNow(String name, String song) {
    return '$name guía: $song';
  }

  @override
  String get liveFollow => 'Seguir';

  @override
  String liveFollowing(String name) {
    return 'Sigues a $name';
  }

  @override
  String get livePaused => 'Pasas página por tu cuenta';

  @override
  String get liveFollowAgain => 'Seguir de nuevo';

  @override
  String get liveEnded =>
      'Ya no se pasa página juntos. Puedes seguir tocando aquí.';

  @override
  String get liveNobody => 'Ahora mismo no guía nadie.';

  @override
  String get liveSongMissing => 'Esta canción no está en tu dispositivo.';

  @override
  String get liveSomeone => 'La persona responsable';

  @override
  String get stageNote => 'Mi nota';

  @override
  String get stageNoteEdit => 'Editar nota';

  @override
  String get stageNoteAdd => 'Añadir una nota propia';

  @override
  String get stageNoteHint =>
      'Se ve en grande en el escenario, solo en este dispositivo. Por ejemplo: cejilla 2, empezar suave.';

  @override
  String get stageNoteHide => 'Ocultar nota';

  @override
  String get stageNoteShow => 'Mostrar nota';

  @override
  String get keysTitle => 'Pedal y teclas';

  @override
  String get keysHint => 'Toca una acción y después pulsa el pedal o la tecla.';

  @override
  String get keysForward => 'Pasar página';

  @override
  String get keysBack => 'Página anterior';

  @override
  String get keysToggle => 'Iniciar y detener el desplazamiento';

  @override
  String get keysNextSong => 'Canción siguiente';

  @override
  String get keysPrevSong => 'Canción anterior';

  @override
  String get keysNote => 'Mostrar u ocultar la nota';

  @override
  String get keysWaiting => 'Pulsa ahora el pedal o la tecla…';

  @override
  String get keysAdd => 'Añadir tecla';

  @override
  String get keysReset => 'Volver a los valores iniciales';

  @override
  String get keysTest => 'Probar';

  @override
  String get keysTestHint =>
      'Pulsa una tecla o el pedal. Aquí verás lo que llega.';

  @override
  String keysTestGot(String key, String action) {
    return '$key: $action';
  }

  @override
  String get keysTestNothing => 'sin acción';

  @override
  String keysTaken(String key, String action) {
    return '«$key» pertenece ahora a «$action».';
  }

  @override
  String keysRemove(String key) {
    return 'Quitar la tecla $key';
  }

  @override
  String get keysNoEscape => 'Escape siempre cierra el escenario.';

  @override
  String get pagesTitle => 'Configurar páginas';

  @override
  String get pagesHint =>
      'Vale en el escenario y en el cancionero, solo para ti. El archivo no cambia.';

  @override
  String get pagesCrop => 'Recortar márgenes';

  @override
  String get pagesCropAuto => 'Automático';

  @override
  String get pagesCropNone => 'Página completa';

  @override
  String pagesCropPercent(String side, int percent) {
    return '$side: $percent %';
  }

  @override
  String get pagesTop => 'Arriba';

  @override
  String get pagesBottom => 'Abajo';

  @override
  String get pagesLeft => 'Izquierda';

  @override
  String get pagesRight => 'Derecha';

  @override
  String get pagesOrder => 'Orden';

  @override
  String get pagesOrderHint =>
      'Una página puede aparecer varias veces, por ejemplo para las repeticiones.';

  @override
  String pagesPage(int n) {
    return 'Página $n';
  }

  @override
  String get pagesRepeat => 'Insertar otra vez';

  @override
  String get pagesRemove => 'Omitir';

  @override
  String get pagesReset => 'Restablecer todo';

  @override
  String get settingsKeysHint => 'Asignar y probar';

  @override
  String get viewVerses => 'Estrofas';

  @override
  String get viewVersesAll => 'Todas';

  @override
  String viewVerse(int n) {
    return 'Estrofa $n';
  }

  @override
  String get pitchTitle => 'Para instrumentos de viento';

  @override
  String get pitchHint =>
      'Algunos instrumentos suenan distinto de lo que leen: una trompeta en si bemol toca un do escrito y suena un si bemol. Elige tu instrumento y la partitura y los acordes aparecerán tal como los tocas. Los demás dejan «Do». Vale para todas las canciones de este dispositivo.';

  @override
  String get pitchC => 'Do (sonido real)';

  @override
  String get pitchBb => 'Si♭';

  @override
  String get pitchEb => 'Mi♭';

  @override
  String get pitchF => 'Fa';

  @override
  String get pitchA => 'La';

  @override
  String pitchShown(String pitch) {
    return 'escrito para $pitch';
  }

  @override
  String playTempo(int percent) {
    return 'Tempo: $percent %';
  }

  @override
  String get playCountIn => 'Cuenta previa';

  @override
  String get playLoop => 'Bucle';

  @override
  String get playLoopPick =>
      'Toca en la partitura el primer compás y el último.';

  @override
  String playLoopBars(int from, int to) {
    return 'Compases $from a $to';
  }

  @override
  String get playLoopChange => 'Cambiar compases';

  @override
  String get playSettings => 'Tempo, bucle, cuenta previa';

  @override
  String get trackTitle => 'Como archivo de audio';

  @override
  String get trackHint =>
      'Para practicar en cualquier reproductor: una voz, varias juntas o cada una por separado. Suena en la tonalidad que se muestra ahora.';

  @override
  String get trackListen => 'Escuchar';

  @override
  String get trackShare => 'Compartir como archivo de audio';

  @override
  String get trackKeep => 'Guardar con la canción';

  @override
  String get trackKept => 'Ahora está en «Archivos».';

  @override
  String get trackMaking => 'Calculando la grabación…';

  @override
  String get trackFailed => 'No se pudo crear el archivo de audio.';

  @override
  String get textReviewTitle => 'Revisar los acordes';

  @override
  String get textReviewHint =>
      'En estas líneas no estaba claro si son acordes o palabras. Elige; abajo ves el resultado.';

  @override
  String textReviewPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas dudosas',
      one: '1 línea dudosa',
    );
    return '$_temp0';
  }

  @override
  String get textReviewChords => 'Acordes';

  @override
  String get textReviewText => 'Palabras';

  @override
  String get textReviewDone => 'Está bien así';

  @override
  String get textReviewResult => 'Resultado';

  @override
  String get doubtChordsOrWords => '¿Acorde o palabra?';

  @override
  String get doubtSomeAreNone => 'No todo en la línea es un acorde.';

  @override
  String get doubtTabs =>
      'Escrito con tabuladores: comprueba que los acordes estén sobre la sílaba correcta.';

  @override
  String get doubtGerman =>
      'Nombres de acordes alemanes: H pasa a B y B pasa a Bb.';

  @override
  String get doubtSmall => 'Las minúsculas se han leído como acordes menores.';

  @override
  String get importZipEmpty =>
      'En el ZIP no hay nada que la aplicación pueda leer.';

  @override
  String get importZipTooLarge => 'El ZIP es demasiado grande.';

  @override
  String get photoImport => 'Fotografiar partituras';

  @override
  String get photoImportHint =>
      'Varias páginas se convierten en una canción con PDF';

  @override
  String get photoTitle => 'Páginas a partir de fotos';

  @override
  String get photoAdd => 'Elegir fotos';

  @override
  String get photoTake => 'Hacer una foto';

  @override
  String get photoName => 'Título de la canción';

  @override
  String get photoTurn => 'Girar';

  @override
  String get photoCrop => 'Recortar';

  @override
  String get photoCropHint =>
      'Arrastra las esquinas hasta el borde de la hoja.';

  @override
  String get photoSave => 'Guardar como canción';

  @override
  String get photoEmpty =>
      'Haz fotos de las páginas o elige fotos. Después puedes girarlas, recortarlas y ordenarlas.';

  @override
  String get photoBad => 'No se puede leer esta imagen.';

  @override
  String get photoOnlyHere => 'Las fotos se quedan en el dispositivo.';

  @override
  String get manyHint => 'Lo que quede vacío no cambia.';

  @override
  String get manyDifferent => 'Distintos';

  @override
  String manySome(int n, int all, String tag) {
    return '$tag ($n de $all)';
  }

  @override
  String manyNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'No puedes cambiar $n canciones. Se quedan como están.',
      one: 'No puedes cambiar 1 canción. Se queda como está.',
    );
    return '$_temp0';
  }

  @override
  String manySaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones cambiadas.',
      one: '1 canción cambiada.',
    );
    return '$_temp0';
  }

  @override
  String manyAll(int n) {
    return 'Editar las $n canciones';
  }

  @override
  String get manyAllHint => 'Artista, compositor, género y etiquetas';

  @override
  String manyDeleteTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '¿Eliminar $n canciones?',
      one: '¿Eliminar 1 canción?',
    );
    return '$_temp0';
  }

  @override
  String get manyDeleteText =>
      'Van a la papelera. Desde allí puedes recuperarlas.';

  @override
  String manyDeleteShared(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de ellas pertenecen a un grupo y allí desaparecen para todos.',
      one: '1 de ellas pertenece a un grupo y allí desaparece para todos.',
    );
    return '$_temp0';
  }

  @override
  String manyDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones eliminadas.',
      one: '1 canción eliminada.',
    );
    return '$_temp0';
  }

  @override
  String dashQuestion(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n nombres llevan un guion. ¿Quién es el artista? Vale para todos.',
      one: 'Un nombre lleva un guion. ¿Quién es el artista?',
    );
    return '$_temp0';
  }

  @override
  String dashArtist(String name) {
    return '«$name»';
  }

  @override
  String get dashKeep => 'Dejar así';

  @override
  String get photoFindEdge => 'Encontrar el borde';

  @override
  String get photoWhole => 'Imagen completa';

  @override
  String get photoEven => 'Quitar sombras';

  @override
  String get photoNoEdge =>
      'No se ha encontrado el borde de la hoja. Arrastra tú las esquinas.';

  @override
  String get photoScan => 'Escanear';

  @override
  String photoOnePiece(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Una obra de $n páginas',
      one: 'Una obra de 1 página',
    );
    return '$_temp0';
  }

  @override
  String photoSingles(int n) {
    return '$n canciones separadas';
  }

  @override
  String photoSinglesDone(int n) {
    return '$n canciones creadas.';
  }

  @override
  String photoTooMany(int n) {
    return 'Como máximo $n imágenes a la vez. Las demás no están aquí.';
  }

  @override
  String get photoMore => 'Añadir páginas';

  @override
  String get photoMoreHint => 'Las páginas nuevas van después de la última.';

  @override
  String get photoMoreOwnFile =>
      'La canción pertenece a un grupo. Las páginas nuevas serán un archivo aparte, para conservar los trazos de los demás.';

  @override
  String get photoFailed => 'No se pudo guardar. Las páginas siguen aquí.';

  @override
  String photoCorner(int n) {
    return 'Mover la esquina $n';
  }

  @override
  String get bookTitle => 'Cancionero';

  @override
  String get bookMake => 'Cancionero en PDF';

  @override
  String get bookHint =>
      'Portada, índice y todas las canciones con números de página en un solo PDF.';

  @override
  String get bookName => 'Título de la portada';

  @override
  String get bookLine => 'Segunda línea';

  @override
  String get bookContents => 'Índice';

  @override
  String get bookAs => 'Como';

  @override
  String get bookText => 'Letra y acordes';

  @override
  String get bookNotes => 'Partitura';

  @override
  String get bookPdf => 'PDF';

  @override
  String get bookLeaveOut => 'Omitir';

  @override
  String get bookNothing => 'nada que imprimir';

  @override
  String get bookCreate => 'Crear PDF';

  @override
  String bookProgress(int done, int all, String song) {
    return '$done de $all: $song';
  }

  @override
  String get bookFailed => 'No se pudo crear el cancionero.';

  @override
  String bookMissing(String songs) {
    return 'En el cancionero sin partitura: $songs';
  }

  @override
  String bookSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String get backupAll => 'Hacer copia de todo';

  @override
  String get backupAllHint =>
      'Un archivo con canciones, partituras, grabaciones, setlists, eventos, anotaciones y ajustes';

  @override
  String get backupOpen => 'Restaurar una copia';

  @override
  String get backupOpenHint =>
      'Primero ves lo que contiene. Nada se sobrescribe sin preguntar.';

  @override
  String get backupSongsOnly => 'Exportar solo las letras';

  @override
  String get backupSongsOnlyHint =>
      'Como archivo JSON, sin partituras ni archivos';

  @override
  String get backupMaking => 'Creando la copia…';

  @override
  String get backupTitle => 'Copia de seguridad';

  @override
  String backupFrom(String date) {
    return 'Copia del $date';
  }

  @override
  String get backupReading => 'Leyendo la copia…';

  @override
  String get backupInvalid => 'Este archivo no es una copia de Songvelope.';

  @override
  String get backupNewer =>
      'Esta copia es de una versión más nueva de la aplicación. Actualiza primero la aplicación.';

  @override
  String backupLine(int fresh, int there) {
    return '$fresh nuevos, $there ya están';
  }

  @override
  String backupLineFiles(int count) {
    return '$count archivos';
  }

  @override
  String get backupAdd => 'Añadir lo que falta';

  @override
  String get backupAddHint =>
      'Lo que ya está en el dispositivo se queda exactamente igual.';

  @override
  String get backupNothingNew => 'Todo lo que hay en la copia ya está aquí.';

  @override
  String get backupReplace => 'Sustituir todo';

  @override
  String get backupReplaceHint =>
      'Borra todo en la aplicación y carga solo la copia.';

  @override
  String backupDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entradas añadidas.',
      one: '1 entrada añadida.',
      zero: 'No había nada nuevo.',
    );
    return '$_temp0';
  }

  @override
  String get backupSignIn =>
      'Después, inicia sesión de nuevo en el servidor. La contraseña no está en la copia.';

  @override
  String get backupVersions => 'Versiones';

  @override
  String get backupFiles => 'Archivos';

  @override
  String get backupMarks => 'Anotaciones';

  @override
  String get backupPractice => 'Práctica';

  @override
  String get backupOther => 'Otros';

  @override
  String get playedTitle => 'Tocadas';

  @override
  String playedLine(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count veces',
      one: '1 vez',
    );
    return '$_temp0, la última el $date';
  }

  @override
  String get playedNever => 'Aún en ninguna setlist pasada';

  @override
  String get songsSortLongAgo => 'Sin tocar desde hace mucho';

  @override
  String get songsSortOften => 'Tocadas a menudo';

  @override
  String get pickSuggested => 'Sugerencias';

  @override
  String get pickSuggestedHint =>
      'Lo que el grupo toca a menudo, pero no últimamente. Lo de la última noche va al final.';

  @override
  String get keysOverview => 'Atajos de teclado';

  @override
  String get keysOverviewHint => 'Para trabajar en el ordenador';

  @override
  String get keysEverywhere => 'En todas partes';

  @override
  String get keysSearch => 'Buscar canciones';

  @override
  String get keysClose => 'Cerrar hoja o menú';

  @override
  String get keysThis => 'Esta lista';

  @override
  String get keysOnPage => 'En una página';

  @override
  String get keysSave => 'Guardar';

  @override
  String get keysEdit => 'Editar canción';

  @override
  String get keysStage => 'Modo escenario';

  @override
  String get keysPlay => 'Reproducir la partitura, parar';

  @override
  String get keysStageOwn => 'Teclas y pedales en el escenario';

  @override
  String get keyNamePageDown => 'Av Pág';

  @override
  String get keyNamePageUp => 'Re Pág';

  @override
  String get keyNameSpace => 'Espacio';

  @override
  String get keyNameEnter => 'Intro';

  @override
  String get keyNameLouder => 'Subir volumen';

  @override
  String get keyNameQuieter => 'Bajar volumen';

  @override
  String get keyNamePlay => 'Tecla de reproducción';

  @override
  String get keyNameNextTrack => 'Pista siguiente';

  @override
  String get keyNamePrevTrack => 'Pista anterior';

  @override
  String get helpGroup => 'Trabajar juntos en el grupo';

  @override
  String get helpGroup1 =>
      'Tablón: los responsables escriben avisos y todos tocan «Leído».';

  @override
  String get helpGroup2 =>
      'Las grabaciones y los enlaces los compartes con el grupo en la canción, en «Archivos». Una vez cargados, suenan también sin conexión.';

  @override
  String get helpGroup3 =>
      'Trazos para todos: en la partitura o en el PDF, abajo en «Capas» → «Dibujar para …». Tus propios trazos no los ve nadie más.';

  @override
  String get helpGroup4 =>
      'Formación: en el evento o en la setlist. Horario: en el ensayo, con tiempos y «Ahora toca».';

  @override
  String get helpGroup5 =>
      'Eventos en tu calendario: Grupos → Eventos → «Suscribirse en el calendario». La dirección es secreta y se puede bloquear.';

  @override
  String get helpPlay => 'Practicar con la partitura';

  @override
  String get helpPlay1 =>
      'El triángulo sobre la partitura la reproduce y el compás avanza con ella. Al lado ajustas tempo, cuenta previa y bucle.';

  @override
  String get helpPlay2 => 'Para un bucle, toca el primer compás y el último.';

  @override
  String get helpPlay3 =>
      'Pista de práctica: en el menú de al lado. Tu voz fuerte y las demás suaves, o al revés, como archivo para compartir.';

  @override
  String get helpPlay4 =>
      '¿Tocas el clarinete o la trompeta? Abre «Tonalidad» y allí «Para instrumentos de viento»: la partitura aparece tal como la tocas.';

  @override
  String get helpStage4 =>
      'Pasar página juntos: escenario → menú → «Guiar a …». Quien sigue puede pasar página por su cuenta en cualquier momento y volver a seguir.';

  @override
  String get helpStage5 =>
      'Los pedales y las teclas se asignan en Ajustes → «Pedal y teclas».';

  @override
  String get helpBackup => 'Copia de seguridad y cambio de dispositivo';

  @override
  String get helpBackup1 =>
      'Ajustes → Copia y exportación → «Hacer copia de todo» lo escribe todo en un archivo. Guárdalo fuera del dispositivo.';

  @override
  String get helpBackup2 =>
      'En el dispositivo nuevo: «Restaurar una copia». Primero ves lo que contiene; lo que ya existe no cambia.';

  @override
  String get songKeyTitle => 'Tonalidad';

  @override
  String songKeyNow(String key) {
    return 'Tonalidad $key';
  }

  @override
  String songKeyMoved(String key, String steps, String original) {
    return 'Tonalidad $key ($steps, original $original)';
  }

  @override
  String songKeyOriginal(String key) {
    return '$key (original)';
  }

  @override
  String get songKeyUnknown =>
      'La canción no indica la tonalidad. Añádela en «Editar» y la verás también aquí.';

  @override
  String get songKeySave => 'Guardar como versión';

  @override
  String get songKeySaveHint =>
      'La canción se abrirá entonces con esta versión. El original no cambia.';

  @override
  String songKeyVersionName(String key) {
    return 'En $key';
  }

  @override
  String songKeySaved(String name) {
    return 'Guardada como «$name». La canción se abre ahora con ella.';
  }

  @override
  String capoShapes(String shape) {
    return 'posiciones como en $shape';
  }

  @override
  String capoSuggested(int fret, String shape) {
    return 'Sugerencia: cejilla $fret, posiciones como en $shape';
  }

  @override
  String get songsJump => 'Ordenar y saltar';

  @override
  String get songsJumpTo => 'Ir a';

  @override
  String songsLetterLine(String letter) {
    return '$letter, elegir letra';
  }

  @override
  String get songsNoArtist => 'Sin artista';

  @override
  String get songsSigns => 'Números y signos';

  @override
  String get helpStart4 =>
      'En Canciones, el botón A–Z o un toque en una línea de separación abre las letras que hay. Allí eliges también si se ordena por título o por artista.';

  @override
  String get accountInBrowser => 'Gestionar la cuenta en el navegador';

  @override
  String zentraleTooOld(String version) {
    return 'Este servidor aún no puede hacerlo. Necesita la versión $version.';
  }

  @override
  String get inviteDays => 'Válida durante';

  @override
  String inviteDaysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get inviteUses => 'Como máximo, tantas personas';

  @override
  String get inviteUsesHint => 'Déjalo vacío para no poner límite';

  @override
  String get inviteUsesInvalid => 'Un número del 1 al 1000';

  @override
  String get inviteCreate => 'Crear invitación';

  @override
  String inviteUntil(String date) {
    return 'Válida hasta el $date';
  }

  @override
  String inviteForPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'para $count personas',
      one: 'para 1 persona',
    );
    return '$_temp0';
  }

  @override
  String songShowsSet(String name) {
    return 'Versión de la setlist «$name»';
  }

  @override
  String get setVersionEdit => 'Editar versión';

  @override
  String get setVersionFrom => 'Empezar de nuevo desde otra versión';

  @override
  String get setVersionFromHint =>
      'Sustituye lo que has cambiado de la canción en esta setlist.';

  @override
  String get setSongInLibrary => 'Abrir en la biblioteca';

  @override
  String get setlistRunFrom => 'Tocar desde aquí';

  @override
  String get versionsInSets => 'En setlists';

  @override
  String get versionCapo => 'Cejilla predeterminada';

  @override
  String get versionCapoHint =>
      'Todos empiezan con ella. Quien toque de otra forma la cambia para sí en la canción.';

  @override
  String capoOnlyMe(String usual) {
    return 'Solo para ti. En la versión: $usual.';
  }

  @override
  String get capoForAll => 'Usar para todos';

  @override
  String get capoAsVersion => 'Como en la versión';

  @override
  String get helpViews5 =>
      'En una setlist, cada canción tiene su propia versión. Toca allí la canción: la tonalidad, la cejilla, la letra y la estructura valen solo para esa setlist. En «Versiones» ves en qué setlists está una canción.';

  @override
  String songKeyMovedShort(String key, String steps, String original) {
    return '$key ($steps, original $original)';
  }

  @override
  String capoShort(int fret, String shape) {
    return '$fret · posiciones de $shape';
  }

  @override
  String stageSizeKeep(String percent) {
    return 'Abrir siempre las canciones al $percent';
  }

  @override
  String get settingsStage => 'Escenario';

  @override
  String get settingsStageHint => 'Tamaño, claro u oscuro';

  @override
  String get settingsStageSize => 'Tamaño de la letra y la partitura';

  @override
  String get settingsStageSizeHint =>
      'Así empieza cada canción. En el escenario cambias el tamaño con dos dedos o con más y menos.';

  @override
  String get settingsStageColours => 'Apariencia';

  @override
  String get helpStage6 =>
      'En una setlist cambias de canción deslizando a izquierda o derecha. Con dos dedos amplías la letra, la partitura y el PDF; el tamaño habitual y claro u oscuro están en Ajustes → «Escenario».';

  @override
  String capoOriginal(String text) {
    return '$text (original)';
  }

  @override
  String capoToOriginal(String capo) {
    return 'Como en el original: $capo';
  }

  @override
  String capoGripsHint(String capo) {
    return '¿Has sacado la letra de una página de guitarra? Entonces suele traer ya las posiciones con $capo, y la aplicación las calcula dos veces.';
  }

  @override
  String capoGripsLikely(String capo) {
    return 'Los acordes de la letra parecen ser ya posiciones con $capo. Entonces la aplicación los calcula ahora dos veces.';
  }

  @override
  String get capoGripsYes => 'Ya son posiciones';

  @override
  String get capoGripsNo => 'No, así suena';

  @override
  String capoGripsDone(String capo) {
    return 'Calculado. Con $capo ves las posiciones de la letra.';
  }

  @override
  String capoSoundsDone(String capo) {
    return '$capo queda guardada como original; los acordes no cambian.';
  }

  @override
  String get capoGripsField => 'Los acordes de la letra son posiciones';

  @override
  String get capoGripsFieldHint =>
      'Así lo escriben las páginas de guitarra. Al guardar se convierten en acordes que suenan; se siguen mostrando las posiciones.';

  @override
  String get fieldCapo => 'Cejilla (original)';

  @override
  String get fieldCapoHint =>
      'En la letra, los acordes están escritos como suenan. Al leer ves las posiciones.';

  @override
  String get namesTitle => '¿Cómo se llama la canción?';

  @override
  String get namesHint => 'El archivo no lo decía todo.';

  @override
  String get namesLater => 'Más tarde';

  @override
  String get namesSwap => 'Intercambiar título y artista';

  @override
  String namesMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'A $n canciones les falta el artista',
      one: 'A una canción le falta el artista',
    );
    return '$_temp0';
  }

  @override
  String get namesMissingHint => 'Completar una tras otra';

  @override
  String get singTitle => 'Cantar con la partitura';

  @override
  String get singOptions => 'Ajustes para cantar';

  @override
  String get singStart => 'Empezar';

  @override
  String get singAgain => 'Otra vez';

  @override
  String get singHear => 'Escuchar la nota';

  @override
  String get singSkip => 'Saltar';

  @override
  String get singInTime => 'A tempo';

  @override
  String get singSteps => 'Nota a nota';

  @override
  String get singTimeHint =>
      'Se cuenta un compás previo. Canta la nota que llega a la línea.';

  @override
  String get singStepsHint =>
      'Continúa en cuanto mantienes la nota un momento.';

  @override
  String singNow(String note) {
    return 'Ahora: $note';
  }

  @override
  String singHigher(String note) {
    return 'Más agudo, hasta $note';
  }

  @override
  String singLower(String note) {
    return 'Más grave, hasta $note';
  }

  @override
  String singResult(int sung, int all) {
    return '$sung de $all notas acertadas';
  }

  @override
  String get singAllRight => 'Todas acertadas.';

  @override
  String singBars(String bars) {
    return 'Practica otra vez: compás $bars';
  }

  @override
  String singBarsAgain(String bars) {
    return 'Repetir compás $bars';
  }

  @override
  String get singWhole => 'Canción entera';

  @override
  String singFromTo(int from, int to) {
    return 'Compases $from a $to';
  }

  @override
  String get singGuide => 'Reproducir también las notas';

  @override
  String get singGuideHint =>
      'Solo con auriculares; si no, el dispositivo se oye a sí mismo.';

  @override
  String get singOctave => 'También vale otra octava';

  @override
  String get singOctaveHint =>
      'Por ejemplo, si cantas una melodía una octava más abajo.';

  @override
  String get singDenied =>
      'Para cantar con la partitura, la aplicación necesita el micrófono. No se graba nada.';

  @override
  String get singMicProblem => 'No se pudo abrir el micrófono.';

  @override
  String get singNothing => 'Nada que cantar';

  @override
  String get singNothingHint => 'Esta voz no tiene notas.';

  @override
  String get rangeTitle => 'Extensión vocal';

  @override
  String get rangeNone =>
      'Canta una vez tu nota más grave y tu nota más aguda.';

  @override
  String get rangeUse =>
      'En las canciones con partitura verás entonces si tu voz queda demasiado aguda o demasiado grave. Se queda solo en este dispositivo.';

  @override
  String get rangeHistory => 'Evolución';

  @override
  String rangeSemitones(int count) {
    return '$count semitonos';
  }

  @override
  String get rangeRemoveDay => 'Eliminar entrada';

  @override
  String get rangeAgain => 'Empezar de nuevo';

  @override
  String get rangeWide => 'Más amplio que tu extensión vocal:';

  @override
  String rangeTooHigh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semitonos',
      one: '1 semitono',
    );
    return '$_temp0 demasiado agudo para ti:';
  }

  @override
  String rangeTooLow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semitonos',
      one: '1 semitono',
    );
    return '$_temp0 demasiado grave para ti:';
  }

  @override
  String rangePart(String low, String high) {
    return '$low a $high';
  }

  @override
  String rangeMove(String steps) {
    return 'Cambiar ($steps)';
  }

  @override
  String get helpPlay5 =>
      'El micrófono junto a ▷ abre «Cantar con la partitura»: ves al momento si aciertas la nota, a tempo o nota a nota. Arrastra la partitura hacia un lado para avanzar o retroceder. Si el sonido llega más tarde que la imagen, ve a Ajustes → «Música» → «Ajustar sonido e imagen». No se graba nada. Tu extensión vocal la cantas en Práctica → «Extensión vocal».';

  @override
  String get giveSetMove => 'Mover';

  @override
  String get giveSetMoveHint =>
      'Sigue siendo una sola setlist. Después pertenece al grupo.';

  @override
  String get giveSetCopy => 'Copiar';

  @override
  String get giveSetCopyHint =>
      'La tuya se queda como está. El grupo recibe una copia.';

  @override
  String giveSetSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones pasan',
      one: '1 canción pasa',
    );
    return '$_temp0 también al grupo.';
  }

  @override
  String giveSetLeft(int count, String titles) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No puedes dar $count canciones al grupo; a los demás les faltan',
      one: 'No puedes dar 1 canción al grupo; a los demás les falta',
    );
    return '$_temp0: $titles';
  }

  @override
  String giveSetDone(String name, String group) {
    return '«$name» pertenece ahora a $group.';
  }

  @override
  String giveSetCopied(String name, String group) {
    return '$group tiene una copia de «$name».';
  }

  @override
  String get sameTitle => 'Ya está en el grupo';

  @override
  String get sameHint =>
      'Si usas la que ya hay, la canción está allí una sola vez. La tuya se queda contigo.';

  @override
  String get sameTake => 'Usar la que ya hay';

  @override
  String get sameGive => 'Dar de todos modos';

  @override
  String get sameTaken => 'No se ha dado nada: el grupo ya tiene la canción';

  @override
  String get leaveNoSongs =>
      'No desaparece ninguna canción. Las tuyas y las de otros grupos se quedan como están.';

  @override
  String leaveSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones de este grupo desaparecen',
      one: '1 canción de este grupo desaparece',
    );
    return '$_temp0 de tu dispositivo. Lo que esté marcado se queda como copia tuya.';
  }

  @override
  String get leaveKeepAll => 'Conservar todas';

  @override
  String get leaveKeepNone => 'Quitar todas';

  @override
  String get leaveMarked => 'Marcada, se queda siempre';

  @override
  String get leaveSets =>
      'Las setlists y los eventos del grupo desaparecen. Las copias se quedan solo en este dispositivo.';

  @override
  String leaveFailed(String titles) {
    return 'No se pudieron conservar estas canciones: $titles';
  }

  @override
  String leaveMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan $count archivos',
      one: 'Falta 1 archivo',
    );
    return '$_temp0 en las copias por no estar en este dispositivo.';
  }

  @override
  String get keepTitle => 'Al salir del grupo';

  @override
  String get keepAsk => 'Decidir entonces';

  @override
  String get keepOriginal => 'Conservar copia: original';

  @override
  String keepVersion(String name) {
    return 'Conservar copia: $name';
  }

  @override
  String accountNotKept(String code) {
    return 'El servidor ha aceptado tu inicio de sesión, pero este dispositivo no pudo guardarlo. Comunica este código: $code';
  }

  @override
  String accountFailed(String code) {
    return 'No ha funcionado. Comunica este código: $code';
  }

  @override
  String ruleByKind(String value) {
    return 'Lo habitual ($value)';
  }

  @override
  String get ruleYes => 'Sí';

  @override
  String get ruleNo => 'No';

  @override
  String get groupLeaveCopies => 'Permitir copias propias';

  @override
  String get groupLeaveCopiesHint =>
      'Con «Sí», los miembros pueden copiar canciones del grupo a su biblioteca y conservarlas al salir. Los responsables siempre pueden. Las canciones propias las conserva cada cual.';

  @override
  String get groupShareNotice => 'Aviso «¿Puedes compartir esto?»';

  @override
  String get groupShareNoticeHint =>
      'Aparece en la ventana con la que alguien da una canción al grupo.';

  @override
  String get copiesYes => 'Los miembros pueden copiar canciones para sí';

  @override
  String get copiesNo =>
      'Solo los responsables pueden copiar canciones para sí';

  @override
  String get shareNotice =>
      '¿Puedes compartir esto? Están permitidas las obras de dominio público, las propias y las que cuentan con un permiso.';

  @override
  String leaveNoCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones desaparecen',
      one: '1 canción desaparece',
    );
    return 'Este grupo no permite copias. $_temp0 de tu dispositivo. Las canciones propias se quedan.';
  }

  @override
  String get leaveSetsOnly =>
      'Las setlists y los eventos del grupo desaparecen.';

  @override
  String get privateAllow => 'Permitir bibliotecas privadas';

  @override
  String get privateAllowHint =>
      'Los miembros pueden sincronizar sus propias canciones entre sus dispositivos a través de este servidor. La organización no ve esas canciones. Si lo desactivas, quedan 30 días para leer y sincronizar.';

  @override
  String get editionMine => 'Mía';

  @override
  String editionNews(String group, String fields) {
    return '$group ha cambiado algo: $fields. Tu edición no ha cambiado.';
  }

  @override
  String get editionTake => 'Aplicar';

  @override
  String get editionLeave => 'Conservar la mía';

  @override
  String get editionText => 'letra';

  @override
  String get editionFacts => 'datos de la canción';

  @override
  String editionTogether(String group) {
    return 'Mantener junto con $group';
  }

  @override
  String editionTogetherOn(String group) {
    return 'Lo que cambies aquí vale también para $group.';
  }

  @override
  String get editionTogetherOff => 'Tus cambios se quedan contigo.';

  @override
  String editionMayNot(String group) {
    return 'No puedes cambiar la canción de $group. Tus cambios se quedan contigo.';
  }

  @override
  String get editionAlsoMine =>
      'Lo que cambies aquí vale también para tu propia edición.';

  @override
  String get editionsTitle => 'Ediciones';

  @override
  String editionOpen(String name) {
    return 'Abrir la edición de $name';
  }

  @override
  String get editionSplit => 'Dejar de agrupar';

  @override
  String get editionGiveHint =>
      'Tu canción se queda contigo y el grupo recibe su propia edición. Ambas aparecen como una sola entrada y se mantienen juntas. Tu voz, tus notas y tus versiones propias no pasan.';

  @override
  String get libraryHint => 'Tus canciones en todos tus dispositivos';

  @override
  String libraryWhat(String server) {
    return 'Tus canciones, partituras, grabaciones, versiones, setlists y anotaciones estarán entonces también en $server y desde allí llegarán a tus otros dispositivos.';
  }

  @override
  String get libraryWho =>
      'Los demás no las ven, tampoco los administradores de tus grupos. Quien opera el servidor puede, técnicamente, acceder a ellas. Los vídeos, la lista de práctica y los eventos propios se quedan en el dispositivo.';

  @override
  String get libraryStart => 'Activar';

  @override
  String get libraryJoin =>
      'Sincronizar también las canciones de este dispositivo';

  @override
  String libraryThere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones están solo en este dispositivo.',
      one: '1 canción está solo en este dispositivo.',
      zero: 'En este dispositivo no hay nada que falte allí.',
    );
    return 'Tienes aquí una biblioteca privada. Ya ves lo que contiene. $_temp0';
  }

  @override
  String get libraryOn => 'Activada';

  @override
  String libraryUsed(String used, String limit) {
    return '$used de $limit ocupados';
  }

  @override
  String libraryNotAllowed(String server) {
    return 'En $server no se permiten las bibliotecas privadas. Lo deciden el operador o los administradores de tu organización.';
  }

  @override
  String get libraryNoServer =>
      'Para esto necesitas una cuenta en un servidor que permita bibliotecas privadas. Te conectas en Ajustes, en «Conectar un servidor».';

  @override
  String libraryUntil(String date) {
    return 'La biblioteca privada ya no está permitida. Hasta el $date tus canciones siguen llegando a tus dispositivos; lo nuevo ya no se sincroniza. Después todo se queda en los dispositivos que lo hayan cargado hasta entonces.';
  }

  @override
  String get libraryOff => 'Desactivar';

  @override
  String get libraryOffTitle => '¿Desactivar la biblioteca privada?';

  @override
  String get libraryOffText =>
      'En este dispositivo se queda todo. ¿Qué hacer con las canciones del servidor?';

  @override
  String get libraryOffKeep => 'Dejarlas allí';

  @override
  String get libraryOffKeepHint =>
      'Ya no se añaden canciones nuevas de este dispositivo. Lo que ya está en la biblioteca sigue sincronizado en todos los dispositivos.';

  @override
  String get libraryOffDelete => 'Eliminarlas allí';

  @override
  String get libraryOffDeleteHint =>
      'Todos tus dispositivos conservan lo que hayan cargado hasta entonces. Las copias de seguridad antiguas del servidor pueden contener todavía las canciones.';

  @override
  String libraryElsewhere(String server) {
    return 'Tu biblioteca privada está en $server. Desactívala allí si quieres trasladarla aquí.';
  }

  @override
  String get librarySameTitle => 'Estas canciones ya existen';

  @override
  String get librarySameText =>
      'En tu biblioteca privada y en este dispositivo:';

  @override
  String get librarySameJoin => 'Unir';

  @override
  String get librarySameBoth => 'Conservar ambas';

  @override
  String librarySameHint(String name) {
    return 'Al unirlas, una letra distinta se conserva como versión «$name».';
  }

  @override
  String get librarySameVersion => 'De este dispositivo';

  @override
  String get privateLibraryTitle => 'Biblioteca privada';

  @override
  String get groupCopies => 'Copias propias';

  @override
  String copiedToMine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones copiadas',
      one: '1 canción copiada',
      zero: 'No se ha copiado nada',
    );
    return '$_temp0';
  }

  @override
  String copiedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones omitidas: ya son tuyas o el grupo no permite copias',
      one: '1 canción omitida: ya es tuya o el grupo no permite copias',
    );
    return '$_temp0';
  }

  @override
  String get guestsTitle => 'Cantar juntos';

  @override
  String get guestsName => 'Invitados';

  @override
  String get guestsOpen => 'Los invitados pueden cantar';

  @override
  String guestsUntil(String time) {
    return 'Abierto hasta las $time';
  }

  @override
  String get guestsCode => 'Código QR';

  @override
  String get guestsIntro =>
      'Los invitados escanean un código QR y siguen las letras en el navegador, sin aplicación ni cuenta. Siempre ven la canción que está en tu escenario.';

  @override
  String get guestsRights =>
      'Las letras suelen estar protegidas. Muestra solo lo que puedas mostrar y solo en un ámbito privado. Que técnicamente se pueda no significa que esté permitido.';

  @override
  String get guestsScan => 'Escanea con la cámara y canta:';

  @override
  String get guestsHow =>
      'Empieza la setlist en este dispositivo: controla lo que ven los invitados. Si la conexión es mala, ellos pasan de canción por su cuenta.';

  @override
  String get guestsTime => '¿Cuánto tiempo?';

  @override
  String get guestsTimeFromNow =>
      'Cuenta de nuevo desde ahora; la dirección no cambia.';

  @override
  String guestsHours(int count) {
    return '$count horas';
  }

  @override
  String get guestsChords => 'Mostrar acordes';

  @override
  String get guestsChordsHint =>
      'Para invitados que tocan. Si no, solo ven la letra.';

  @override
  String get guestsSongs => '¿Qué canciones?';

  @override
  String get guestsNoText => 'No hay letra';

  @override
  String get guestsStart => 'Mostrar a los invitados';

  @override
  String get guestsApply => 'Aplicar cambios';

  @override
  String get guestsEnd => 'Terminar';

  @override
  String guestsElsewhere(String time) {
    return 'Tu grupo ya muestra algo a los invitados, abierto hasta las $time, desde otro dispositivo. Si empiezas aquí, lo sustituye.';
  }

  @override
  String get guestsOffline =>
      'Sin conexión con el servidor. Los invitados que ya están pueden seguir pasando canciones por su cuenta.';

  @override
  String get guestsNotSynced =>
      'La setlist aún no está completa en el servidor. Inténtalo de nuevo tras la sincronización.';

  @override
  String get guestsNotAllowed => 'Cantar juntos no está permitido aquí';

  @override
  String get guestsNoServer =>
      'Para esto, la setlist tiene que pertenecer a un grupo o estar en tu biblioteca privada en un servidor.';

  @override
  String get guestsOldServer =>
      'Este servidor aún no puede hacerlo. Necesita la versión 0.1.12 o posterior, y tú tienes que poder planificar las setlists del grupo.';

  @override
  String get guestsAskAdmin =>
      'Los administradores de la organización lo activan en el grupo, en Administrar → «Organización» → «Reglas».';

  @override
  String get guestsAskOperator =>
      'Quien opera el servidor lo activa en la página del operador.';

  @override
  String get guestsAllow => 'Permitir cantar juntos';

  @override
  String get guestsAllowHint =>
      'Los responsables y quienes planifican pueden hacer que las setlists se lean sin cuenta durante unas horas. Solo para un ámbito privado. Si lo desactivas, lo que esté abierto termina de inmediato.';

  @override
  String get organizationTitle => 'Organización';

  @override
  String get organizationRename => 'Cambiar el nombre de la organización';

  @override
  String get exerciseStart => 'Empezar ejercicio';

  @override
  String get exerciseHear => 'Escuchar el ejemplo';

  @override
  String get exerciseExample => 'Ejemplo';

  @override
  String get exerciseAllNotes => 'Mostrar todas las notas';

  @override
  String get exerciseHow =>
      'Las notas avanzan hacia una línea. Un punto muestra dónde está tu voz en ese momento, y la línea de abajo, si tienes que subir o bajar.';

  @override
  String get viewAutoClef => 'Clave según el registro';

  @override
  String get viewAutoClefHint =>
      'Los pasajes graves van en clave de fa y los agudos en clave de sol. Solo para ti.';

  @override
  String get stageColumns => 'Columnas para la letra';

  @override
  String get stageColumnsAuto => 'Automático';

  @override
  String get stageColumnsHint =>
      'En pantallas grandes, toda la canción se ve en columnas, lo más grande posible. Con 1 va en una sola columna que se desplaza.';

  @override
  String get stageFitAll => 'Mostrar todo a la vez';

  @override
  String get partsTitle => 'Voces de la partitura';

  @override
  String get partsHint =>
      'Toca una voz para asignarle otra voz o un instrumento. Si quieres cambiar notas sueltas, puedes duplicarla antes.';

  @override
  String get partsAssign => 'Asignar voz o instrumento';

  @override
  String partsAssigned(String before, String now) {
    return '«$before» es ahora «$now».';
  }

  @override
  String get partsDuplicate => 'Duplicar';

  @override
  String get partsUp => 'Subir';

  @override
  String get partsDown => 'Bajar';

  @override
  String get partsRemove => 'Quitar voz';

  @override
  String partsRemoveBody(String name) {
    return '¿Quitar «$name» con todas sus notas de esta canción?';
  }

  @override
  String get partsFromFile => 'Voz desde un archivo';

  @override
  String get partsAdd => 'Añadir';

  @override
  String get partsVoice => 'Canto';

  @override
  String get partsInstrument => 'Instrumento';

  @override
  String get partsOwnName => 'Nombre propio';

  @override
  String partsOtherKey(String file, String song) {
    return 'El archivo está en $file y la canción en $song.';
  }

  @override
  String partsFitKey(String key, String steps) {
    return 'Adaptar a $key ($steps)';
  }

  @override
  String partsSameKey(String key) {
    return 'Misma tonalidad: $key';
  }

  @override
  String partsOtherBars(int file, int song) {
    return 'El archivo tiene $file compases y la canción $song. Comprueba después que todo encaje.';
  }

  @override
  String get instrumentOrgan => 'Órgano';

  @override
  String get instrumentElectricGuitar => 'Guitarra eléctrica';

  @override
  String get instrumentBassGuitar => 'Bajo eléctrico';

  @override
  String get instrumentViolin => 'Violín';

  @override
  String get instrumentViola => 'Viola';

  @override
  String get instrumentCello => 'Violonchelo';

  @override
  String get instrumentDoubleBass => 'Contrabajo';

  @override
  String get instrumentFlute => 'Flauta';

  @override
  String get instrumentOboe => 'Oboe';

  @override
  String get instrumentClarinet => 'Clarinete';

  @override
  String get instrumentSaxophone => 'Saxofón';

  @override
  String get instrumentTrumpet => 'Trompeta';

  @override
  String get instrumentHorn => 'Trompa';

  @override
  String get instrumentTrombone => 'Trombón';

  @override
  String get partsManage => 'Asignar, duplicar y añadir voces';

  @override
  String get helpPlay6 =>
      'En Práctica → «Ejercicios», cada ejercicio muestra primero un ejemplo. «Empezar ejercicio» lo abre en grande y un punto muestra tu voz.';

  @override
  String get helpViews6 =>
      'En «Voces» indicas quién canta o toca cada voz, la duplicas, añades una desde otro archivo o le asignas grabaciones. Indica tu voz en Ajustes → «Música»: al practicar se abre entonces directamente tu línea.';

  @override
  String get helpStart5 =>
      'Los archivos del correo o de «Archivos» también los abres directamente: Compartir o «Abrir con» → Songvelope.';

  @override
  String get helpStart6 =>
      'Si al importar falta el título o el artista, la aplicación lo pregunta. Con muchos archivos, debajo de la lista pone a cuántos les falta todavía el artista.';

  @override
  String get helpViews7 =>
      'Tablatura: en «Partitura», arriba en «Vista» → «Tablatura bajo la partitura»; en «Combinada», la capa «Tablatura». Eliges guitarra, bajo o ukelele. Si el archivo no indica trastes, la aplicación busca unos fáciles de tocar.';

  @override
  String get helpViews8 =>
      'Si una canción viene de una página de guitarra, la letra trae las posiciones. La aplicación guarda la cejilla como original y las calcula. En canciones más antiguas: «Cejilla» → elegir traste → «Ya son posiciones».';

  @override
  String get helpStage7 =>
      'En pantallas grandes, toda la letra se ve en columnas, lo más grande posible. Escenario → menú → «Columnas para la letra» lo cambia.';

  @override
  String get notesDrawing => 'Dibujando la partitura…';

  @override
  String get notesFailed => 'No se pudo dibujar la partitura.';

  @override
  String get notesRetry => 'Intentar de nuevo';

  @override
  String notesCode(String code) {
    return 'Código: $code';
  }

  @override
  String get musicNamesTitle => 'Nombres de las notas';

  @override
  String get musicNamesGerman => 'Alemán: H, B';

  @override
  String get musicNamesInternational => 'Internacional: B, Bb';

  @override
  String get musicNamesHint =>
      'Vale solo para lo que se muestra, también en los PDF y en la página para invitados. Al editar y en los archivos siempre se usa la escritura internacional.';

  @override
  String musicNamesExample(String chords) {
    return 'Se verá así: $chords';
  }

  @override
  String get musicNamesEditing =>
      'Aquí vale la escritura internacional: B es H y Bb es B.';

  @override
  String get musicVoiceTitle => 'Sonido del canto';

  @override
  String get musicVoiceHint =>
      'Así suenan las voces cantadas al reproducir, en las pistas de práctica y en los archivos de audio, aunque el archivo indique un coro.';

  @override
  String get musicVoicePiano => 'Piano';

  @override
  String get musicVoiceOrgan => 'Órgano';

  @override
  String get musicVoiceFlute => 'Flauta';

  @override
  String get musicVoiceStrings => 'Cuerdas';

  @override
  String get musicVoiceChoir => 'Coro';

  @override
  String get musicVoiceFile => 'Como en el archivo';

  @override
  String get onboardingMusicTitle => '¿Cómo lees y practicas?';

  @override
  String get onboardingMusicBody =>
      'Puedes cambiar ambas cosas más tarde en Ajustes → «Música».';

  @override
  String get voicesWithoutNotes => 'Sin partitura';

  @override
  String get voicesWithoutNotesHint =>
      'Estas voces no aparecen en la partitura. Asígnalas y sus archivos estarán en la voz correcta.';

  @override
  String get voicesMatch => 'Asignar';

  @override
  String voicesMatchTitle(String name) {
    return '¿A qué voz pertenece «$name»?';
  }

  @override
  String get voicesFiles => 'Asignar archivos';

  @override
  String voicesFilesTitle(String name) {
    return 'Archivos para $name';
  }

  @override
  String get voicesNoFiles =>
      'Esta canción aún no tiene archivos. Añádelos en «Archivos».';

  @override
  String get voicesMine => 'Tu voz';

  @override
  String myVoiceInherited(String voices) {
    return '$voices (como en los ajustes)';
  }

  @override
  String copyJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones vinculadas a las tuyas',
      one: '1 canción vinculada a la tuya',
    );
    return '$_temp0';
  }

  @override
  String copyHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ya estaban en tu biblioteca',
      one: '1 ya estaba en tu biblioteca',
    );
    return '$_temp0';
  }

  @override
  String copyRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count omitidas: allí no se permiten copias',
      one: '1 omitida: allí no se permiten copias',
    );
    return '$_temp0';
  }

  @override
  String get copyIsHere => 'Ya está en tu biblioteca';

  @override
  String get copyWhat =>
      'Las copias son tuyas y se quedan aunque salgas del grupo. La copia y la canción del grupo aparecen como una sola entrada.';

  @override
  String copyChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copiar $count canciones',
      one: 'Copiar 1 canción',
      zero: 'Elegir canciones',
    );
    return '$_temp0';
  }

  @override
  String get copySameTitle => 'Ya tienes esto con el mismo nombre';

  @override
  String copySameMore(int count) {
    return 'y $count más';
  }

  @override
  String get copySameJoin => 'Vincular a mi canción';

  @override
  String get copySameJoinHint =>
      'Las dos aparecen entonces como una sola entrada. Tu canción se queda como está; lo que es igual se mantiene en común.';

  @override
  String get copySameCopy => 'Copiar además';

  @override
  String get copySameCopyHint => 'Después tendrás la canción dos veces.';

  @override
  String get copySameLeave => 'Omitir';

  @override
  String get copiesRuleYes =>
      'Permitido en todas partes. Lo ha decidido la organización o el servidor.';

  @override
  String get copiesRuleNo =>
      'No permitido, tampoco para los responsables. Lo ha decidido la organización o el servidor.';

  @override
  String get orgAdminsOnly =>
      'Esta página es para administradores de la organización.';

  @override
  String get orgManage => 'Administrar la organización';

  @override
  String get orgOperator => 'Administrar el servidor (operador)';

  @override
  String get orgNewHint =>
      'Otras organizaciones las crea el operador del servidor.';

  @override
  String get orgTabGroups => 'Grupos';

  @override
  String get orgTabPeople => 'Personas';

  @override
  String get orgTabInvites => 'Invitaciones';

  @override
  String get orgTabRules => 'Reglas';

  @override
  String get orgTabLog => 'Registro';

  @override
  String get orgNoGroups =>
      'Aún no hay grupos. Las canciones y setlists siempre pertenecen a un grupo.';

  @override
  String get orgGroupDelete => 'Eliminar grupo';

  @override
  String orgGroupDeleteBody(String name) {
    return '¿Eliminar «$name» con todas sus setlists, eventos y versiones? Las canciones se quedan en la organización. Durante 30 días puedes recuperar el grupo.';
  }

  @override
  String get orgGroupsDeleted => 'Grupos eliminados';

  @override
  String get orgGroupsDeletedHint =>
      'Se quedan aquí 30 días. Las invitaciones no vuelven a ser válidas después.';

  @override
  String orgStorageFree(String used) {
    return 'Espacio: $used ocupados';
  }

  @override
  String orgStorageTrash(String used) {
    return 'De ellos, $used en la papelera';
  }

  @override
  String get orgPeopleHint =>
      'Los administradores gestionan todo. Los bibliotecarios cuidan todas las canciones. Quién es responsable de un grupo o planifica setlists se ve en el grupo.';

  @override
  String get orgLastAdmin =>
      'Una organización siempre conserva un administrador. Nombra primero a otra persona si quieres ceder el rol.';

  @override
  String get orgPersonGroups => 'Grupos y roles…';

  @override
  String orgPersonGroupsOf(String name) {
    return 'Grupos de $name';
  }

  @override
  String get orgNotIn => 'No está';

  @override
  String get orgPersonRemove => 'Quitar de la organización';

  @override
  String orgPersonRemoveBody(String name, String org) {
    return '$name pierde el acceso a todos los grupos y canciones de «$org». La cuenta se conserva.';
  }

  @override
  String get orgInviteWhere => '¿Adónde invitar?';

  @override
  String get orgInviteOnly => 'Solo a la organización, aún a ningún grupo';

  @override
  String get orgInvitesOpen => 'Invitaciones abiertas';

  @override
  String get orgInvitesNone => 'No hay invitaciones abiertas.';

  @override
  String orgInviteUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'usada $count veces',
      one: 'usada 1 vez',
      zero: 'aún sin usar',
    );
    return '$_temp0';
  }

  @override
  String orgInviteUsedOf(int count, int max) {
    return 'usada $count de $max veces';
  }

  @override
  String get orgInviteRevoke => 'Retirar invitación';

  @override
  String get orgInviteRevokeBody =>
      'El enlace dejará de funcionar. Quien ya se haya unido se queda.';

  @override
  String get orgRulesHint =>
      'Valen para todos los grupos de esta organización.';

  @override
  String get orgRuleServerYes =>
      'El operador del servidor lo permite en todas partes.';

  @override
  String get orgRuleServerNo => 'El operador del servidor no lo permite.';

  @override
  String get orgCopies => 'Copiar canciones a la biblioteca propia';

  @override
  String get orgCopiesHint =>
      'Si deciden los grupos: los responsables siempre pueden; los miembros pueden en las bandas y en los demás no, salvo que el grupo lo ajuste de otro modo.';

  @override
  String get orgCopiesGroups => 'Cada grupo decide';

  @override
  String get orgCopiesYes => 'Permitido en todas partes';

  @override
  String get orgCopiesNo =>
      'No permitido en ninguna parte, tampoco para los responsables';

  @override
  String get orgMore => 'Más';

  @override
  String get orgAccountPage => 'Acceso para la página web propia';

  @override
  String get orgAccountPageHint =>
      'Mostrar eventos, setlists o títulos de canciones en la página web propia. Abre la página de la cuenta en el navegador.';

  @override
  String get orgClose => 'Cerrar la organización';

  @override
  String get orgCloseHint =>
      'Quita a todos los miembros los grupos, canciones y setlists. Durante 30 días el operador puede recuperarla.';

  @override
  String get orgCloseBody =>
      'Todos los miembros pierden de inmediato el acceso a los grupos, canciones y setlists. Las canciones propias y las cuentas se conservan. Durante 30 días el operador del servidor puede recuperarlo todo; después queda eliminado definitivamente.';

  @override
  String orgCloseType(String name) {
    return 'Para confirmar, escribe «$name»';
  }

  @override
  String get orgLogNone => 'Aún no hay entradas.';

  @override
  String get orgLogHint =>
      '¿Quién ha cambiado roles, invitado, quitado o eliminado? El servidor borra por sí mismo las entradas antiguas.';

  @override
  String get orgLogOperator => 'Operador del servidor';

  @override
  String get orgLogGone => 'Cuenta eliminada';

  @override
  String get orgLogSomebody => 'Alguien';

  @override
  String get orgLogGroup => 'Grupo';

  @override
  String orgLogRole(String person, String from, String to) {
    return 'Rol de $person: $from → $to';
  }

  @override
  String orgLogAdded(String person, String role) {
    return 'Persona añadida: $person ($role)';
  }

  @override
  String orgLogRemoved(String person) {
    return 'Persona quitada: $person';
  }

  @override
  String get orgLogLeft => 'Ha salido';

  @override
  String get orgLogJoined => 'Se ha unido con una invitación';

  @override
  String orgLogInvite(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Invitación creada, válida $days días',
      one: 'Invitación creada, válida 1 día',
    );
    return '$_temp0';
  }

  @override
  String get orgLogInviteRevoked => 'Invitación retirada';

  @override
  String orgLogDeleted(String what) {
    return 'Eliminado: $what';
  }

  @override
  String orgLogRestored(String what) {
    return 'Recuperado: $what';
  }

  @override
  String orgLogPurged(String what) {
    return 'Eliminado definitivamente: $what';
  }

  @override
  String get orgLogGroupCreated => 'Grupo creado';

  @override
  String orgLogRenamed(String from, String to) {
    return 'Cambio de nombre: $from → $to';
  }

  @override
  String orgLogRule(String rule) {
    return 'Regla cambiada: $rule';
  }

  @override
  String get orgLogLimit => 'Límite de espacio';

  @override
  String get orgLogAccountDeleted => 'Cuenta eliminada';

  @override
  String get orgLogKeys => 'Acceso para páginas web cambiado';

  @override
  String get orgLogExported => 'Organización exportada';

  @override
  String get orgLogImported => 'Organización traída de otro servidor';

  @override
  String get singCue => 'Dar la próxima nota de entrada';

  @override
  String get singCueHint =>
      'Suena brevemente en el silencio, antes de que te toque otra vez.';

  @override
  String get singVolume => 'Volumen de las notas';

  @override
  String get singBreathe => 'Respirar';

  @override
  String singBreatheNext(String note) {
    return 'Respira y sigue con $note';
  }

  @override
  String get exercisePause => 'Pausa para respirar';

  @override
  String get exercisePauseNone => 'Ninguna';

  @override
  String get exercisePauseShort => 'Corta (2 tiempos)';

  @override
  String get exercisePauseLong => 'Larga (4 tiempos)';

  @override
  String get tunerPluck => 'Pulsa o frota una cuerda…';

  @override
  String get tuningViola => 'Viola';

  @override
  String get tuningCello => 'Violonchelo';

  @override
  String get tuningMandolin => 'Mandolina';

  @override
  String get tuningBanjo => 'Banyo (5 cuerdas)';

  @override
  String get tuningStandard => 'Estándar';

  @override
  String get tuningChromaticHint =>
      'Cualquier nota, también para viento y canto';

  @override
  String get tuningHalfDown => 'Un semitono más grave';

  @override
  String get tuningFiveStrings => '5 cuerdas';

  @override
  String get tuningBaritone => 'Barítono';

  @override
  String tunerLow(int cents) {
    return '$cents cents demasiado grave';
  }

  @override
  String tunerHigh(int cents) {
    return '$cents cents demasiado agudo';
  }

  @override
  String get tunerMuchLow => 'Demasiado grave, y mucho';

  @override
  String get tunerMuchHigh => 'Demasiado agudo, y mucho';

  @override
  String get tunerTighten => 'tensar la cuerda';

  @override
  String get tunerLoosen => 'aflojar la cuerda';

  @override
  String tunerHz(String hz, String goal) {
    return '$hz Hz, objetivo $goal Hz';
  }

  @override
  String tunerGiving(String note) {
    return 'Así suena $note';
  }

  @override
  String tunerGive(String note) {
    return 'Escuchar $note';
  }

  @override
  String get tunerAllDone => 'Todas las cuerdas afinadas';

  @override
  String tunerString(String note) {
    return 'Cuerda $note: escuchar y afinar';
  }

  @override
  String get tunerAuto =>
      'La aplicación reconoce la cuerda. Toca una para oírla y afinar solo esa.';

  @override
  String get tunerAutoAgain => 'Reconocer la cuerda otra vez automáticamente';

  @override
  String get tunerAgain => 'Desde el principio';

  @override
  String get tunerA4 => 'Nota de afinación';

  @override
  String get tunerA4Hint =>
      'Esta es la altura del la. 440 Hz es lo habitual; las orquestas suelen tocar a 442 o 443 Hz y la música antigua a 415 Hz. Todos los instrumentos tienen que estar ajustados igual.';

  @override
  String get tunerShowStrobe => 'Mostrar como franjas';

  @override
  String get tunerShowArc => 'Mostrar como aguja';

  @override
  String get learnTitle => 'Entender';

  @override
  String get learnHint => 'Canto, instrumentos y teoría en breve';

  @override
  String get learnVoice => 'Canto';

  @override
  String get learnTheory => 'Teoría';

  @override
  String get learnPractice => 'Practicar bien, tocar juntos';

  @override
  String get learnDrums => 'Batería';

  @override
  String get learnSearch => 'Buscar, por ejemplo «respirar»';

  @override
  String get learnSearchClear => 'Borrar búsqueda';

  @override
  String get learnNothing =>
      'Aún no hay ninguna ficha sobre esto. Prueba con otra palabra.';

  @override
  String get learnProblems => '¿Qué no te sale?';

  @override
  String learnMore(int count) {
    return 'Mostrar las $count';
  }

  @override
  String get learnWays => 'Desde el principio';

  @override
  String learnProgress(int done, int all) {
    return '$done de $all probadas';
  }

  @override
  String get learnLevel1 => 'Para empezar';

  @override
  String get learnLevel2 => 'Cuando eso ya salga';

  @override
  String get learnLevel3 => 'Para quien ya sabe más';

  @override
  String get learnFirst => 'Esto ayuda enseguida';

  @override
  String get learnBehind => 'Esto suele haber detrás';

  @override
  String get learnGist => 'En pocas palabras';

  @override
  String get learnTry => 'Pruébalo ahora';

  @override
  String get learnMistake => 'Error frecuente';

  @override
  String learnMyth(String what) {
    return 'Mito: $what';
  }

  @override
  String get learnSign => 'Así notas que te sale';

  @override
  String get learnCare => 'Cuándo ir al médico';

  @override
  String get learnTried => 'Probada';

  @override
  String learnNext(String title) {
    return 'Siguiente: $title';
  }

  @override
  String learnGoExercise(String name) {
    return 'Ejercicio: $name';
  }

  @override
  String get learnExercises => 'Cómo se hace bien, errores frecuentes y mitos';

  @override
  String notesMoved(String key, String original, String steps) {
    return 'Ahora $key en vez de $original ($steps)';
  }

  @override
  String notesMovedSteps(String steps) {
    return 'Transportado $steps';
  }

  @override
  String notesFromBar(int bar) {
    return 'Desde el compás $bar';
  }

  @override
  String notesStartsAt(int bar) {
    return 'La reproducción empieza en el compás $bar';
  }

  @override
  String get notesFromStart => 'Desde el principio';

  @override
  String get notesTapHint => 'Consejo: toca un compás para saltar a él.';

  @override
  String notesPartsCount(int count) {
    return '$count voces';
  }

  @override
  String get notesManageVoices => 'Gestionar voces';

  @override
  String notesPercent(int percent) {
    return '$percent %';
  }

  @override
  String get hearMyself => 'Tu propia voz en los auriculares';

  @override
  String get hearMyselfHint => 'Te oyes amplificado mientras cantas.';

  @override
  String get hearMyselfWireless =>
      'Solo funciona con cable: por Bluetooth tu voz volvería claramente tarde.';

  @override
  String get hearMyselfNone =>
      'Conecta unos auriculares con cable. Por el altavoz, pitaría.';

  @override
  String get hearMyselfBoost => 'Amplificación';

  @override
  String get hearMyselfCare => 'Empieza bajito y cuida tus oídos.';

  @override
  String get singWords => 'Tamaño del texto al cantar';

  @override
  String get singWordsExample => 'A-le-lu-ya';

  @override
  String get singDragHint =>
      'Arrastra la partitura hacia un lado para avanzar o retroceder.';

  @override
  String get singPlace => 'Lugar en la canción';

  @override
  String singAtBar(int bar) {
    return 'Compás $bar';
  }

  @override
  String get soundSync => 'Ajustar sonido e imagen';

  @override
  String get soundSyncHint =>
      'El punto debe cruzar la línea justo cuando suena el clic. Mueve el control hasta que ambas cosas coincidan. Con otros auriculares puede convenir otro valor.';

  @override
  String soundSyncMillis(String ms) {
    return '$ms ms';
  }

  @override
  String get soundSyncEarlier => 'Imagen antes';

  @override
  String get soundSyncLater => 'Imagen después';

  @override
  String get soundSyncTap => 'Toca al ritmo de los clics';

  @override
  String soundSyncTapMore(int count) {
    return 'Sigue, faltan $count';
  }

  @override
  String get soundSyncTapHint =>
      'No mires el punto, escucha solo el clic. El resultado es un buen comienzo; lo afinas con el control.';

  @override
  String get soundSyncMeasured =>
      'Aplicado. Si aún no encaja del todo, usa el control.';

  @override
  String songKeyCurrent(String key) {
    return '$key (actual)';
  }

  @override
  String songKeyOfVersion(String key) {
    return '$key (versión)';
  }

  @override
  String get songKeySteps => 'Semitonos';

  @override
  String get songKeyOctaves => 'Octava';

  @override
  String get pitchForC => 'Canto, guitarra, piano, flauta, violín, trombón';

  @override
  String get pitchForBb => 'Trompeta, clarinete, saxofón soprano y tenor';

  @override
  String get pitchForEb => 'Saxofón alto y barítono';

  @override
  String get pitchForF => 'Trompa, corno inglés';

  @override
  String get pitchForA => 'Clarinete en la';

  @override
  String get songRightsTitle => 'Las canciones tienen derechos';

  @override
  String get songRightsIntro =>
      'La mayoría de las letras, partituras y arreglos están protegidos; en Alemania, hasta 70 años después de la muerte de todos los autores.';

  @override
  String get songRights1 =>
      'Usa canciones que hayas escrito tú, que sean libres o para las que tengas permiso.';

  @override
  String get songRights2 =>
      'Por lo general, tampoco puedes fotografiar o escanear partituras sin más, ni siquiera solo para ti.';

  @override
  String get songRights3 =>
      'Un cuaderno de partituras comprado no da permiso para copiar ni compartir.';

  @override
  String get songRightsYours =>
      'La aplicación no lo comprueba. Tú respondes de lo que añades, compartes y muestras.';

  @override
  String get aiServiceTitle => '¿Enviar al servicio de IA?';

  @override
  String aiServiceBody(String address) {
    return 'La foto o el PDF va a $address. Allí valen las reglas de ese servicio.';
  }

  @override
  String get aiServiceSend => 'Enviar';

  @override
  String get appLegalTitle => 'Datos sobre la aplicación';

  @override
  String get appLegalPrivacy => 'Privacidad de la aplicación';

  @override
  String get appLegalTerms => 'Notas de uso';

  @override
  String get appLegalSupport => 'Ayuda y contacto';

  @override
  String get legalTerms => 'Condiciones de uso';

  @override
  String get legalOperator => 'Datos del operador';

  @override
  String legalOperatorNotice(String server) {
    return 'Datos del operador del servidor $server. No proceden del proveedor de la aplicación.';
  }

  @override
  String get legalNoTerms => 'El operador no ha indicado condiciones de uso.';

  @override
  String legalOutside(String address) {
    return 'El operador las muestra en una página propia: $address';
  }

  @override
  String get legalOpenOutside => 'Abrir página';

  @override
  String legalUpdated(String date) {
    return 'Versión del $date';
  }

  @override
  String get termsAgree =>
      'He leído las condiciones de uso del operador y las acepto.';

  @override
  String get termsNeeded =>
      'Para tener una cuenta en este servidor tienes que aceptar las condiciones de uso del operador.';

  @override
  String get termsNew =>
      'El operador de este servidor te pide que leas sus condiciones de uso.';

  @override
  String get termsRead => 'Leer';

  @override
  String get termsAccept => 'Aceptar';

  @override
  String get serverConnect => 'Conectar un servidor';

  @override
  String get serverConnectHint => 'Para grupos, canciones y setlists en común';

  @override
  String get learnNoAdvice => 'Esto no sustituye el consejo de un médico.';

  @override
  String get hearMyselfWarn =>
      'Demasiado volumen daña el oído. Ponlo bajo al principio.';

  @override
  String get hearMyselfOn => 'Activar';

  @override
  String get reportContent => 'Denunciar contenido';

  @override
  String reportTo(String server) {
    return 'La denuncia va al operador del servidor $server, no al grupo ni al proveedor de la aplicación.';
  }

  @override
  String get reportCopyright => 'Infringe derechos de autor';

  @override
  String get reportPersonal =>
      'Muestra datos personales o personas sin permiso';

  @override
  String get reportIllegal => 'Está prohibido por otro motivo';

  @override
  String get reportOther => 'Otra cosa';

  @override
  String get reportComment => '¿Qué está mal?';

  @override
  String get reportSend => 'Denunciar';

  @override
  String get reportDone => 'Denunciado. El operador lo revisará.';

  @override
  String get reportGone => 'Este contenido ya no está en el servidor.';

  @override
  String get guestsConfirm => 'Tengo permiso para mostrar estas canciones';

  @override
  String get rightsMore => 'Más información';

  @override
  String get photoRights =>
      'Por lo general, las partituras protegidas no se pueden copiar ni siquiera para uso privado.';

  @override
  String get confirmMailTitle => 'Mira tu correo';

  @override
  String confirmMailText(String email) {
    return 'El servidor ha enviado un correo a $email. Abre el enlace que contiene y confirma. Después vuelve aquí e inicia sesión. ¿No ha llegado nada? Mira en la carpeta de spam.';
  }

  @override
  String get confirmMailHint =>
      'Después recibirás un correo con un enlace. En esa página confirmas tu dirección y lees las condiciones de uso del servidor, si las hay.';

  @override
  String get splitTitle => 'Dividir en canciones';

  @override
  String splitSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String splitPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String splitBook(int n) {
    return '$n páginas: dividir en canciones sueltas';
  }

  @override
  String get splitFromContents =>
      'Del índice. Puedes cambiar los títulos y las páginas.';

  @override
  String get splitCheck => 'Puedes cambiar los títulos y las páginas.';

  @override
  String get splitNone =>
      'Aún no hay canciones. En «Páginas», toca las páginas en las que empieza una canción.';

  @override
  String get splitAll => 'Seleccionar todas';

  @override
  String get splitNoneOf => 'No seleccionar ninguna';

  @override
  String get splitTap => 'Toca cada página en la que empieza una canción.';

  @override
  String get splitBegins => 'Aquí empieza una canción';

  @override
  String get splitLarger => 'Mostrar las páginas más grandes';

  @override
  String get splitSmaller => 'Mostrar las páginas más pequeñas';

  @override
  String splitRange(int first, int last) {
    return 'Páginas $first a $last';
  }

  @override
  String get splitFirst => 'Primera página';

  @override
  String get splitLast => 'Última página';

  @override
  String get splitShared => 'Dos canciones pueden compartir una página.';

  @override
  String get splitTake => 'Aplicar';

  @override
  String get splitThere =>
      'Ya hay una canción con este nombre en tu biblioteca.';

  @override
  String splitMake(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Crear $n canciones',
      one: 'Crear 1 canción',
      zero: 'Crear canciones',
    );
    return '$_temp0';
  }

  @override
  String get splitStays =>
      'Cada canción recibe su propio PDF. El libro se queda como está.';

  @override
  String splitProgress(int done, int all) {
    return '$done de $all canciones creadas';
  }

  @override
  String get splitStop => 'Parar';

  @override
  String splitDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones creadas',
      one: '1 canción creada',
    );
    return '$_temp0';
  }

  @override
  String splitFailed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'No se pudieron crear $n canciones.',
      one: 'No se pudo crear 1 canción.',
    );
    return '$_temp0';
  }

  @override
  String get splitToSongs => 'Ir a las canciones';

  @override
  String get markTitle => 'Marcadores';

  @override
  String markThis(int n) {
    return 'Marcar la página $n';
  }

  @override
  String get markSearch => 'Buscar títulos';

  @override
  String get markOwn => 'Tus marcadores';

  @override
  String get markContents => 'Índice';

  @override
  String get markHint => 'Las páginas marcadas aparecen aquí, solo para ti.';

  @override
  String get markRename => 'Cambiar nombre';

  @override
  String get markRemove => 'Quitar marcador';

  @override
  String markLeftOut(int n) {
    return 'La página $n se ha omitido al configurar las páginas.';
  }

  @override
  String get splitMade => 'Creada';

  @override
  String get inkStamps => 'Sellos';

  @override
  String get inkStampsHint =>
      'Después toca la página. Arrastrando se mueve un sello.';

  @override
  String get inkText => 'Texto';

  @override
  String get inkThin => 'Pequeño y fino';

  @override
  String get inkMiddle => 'Mediano';

  @override
  String get inkThick => 'Grande y grueso';

  @override
  String get stampAccent => 'Acento';

  @override
  String get stampFermata => 'Calderón';

  @override
  String get stampBreath => 'Respiración';

  @override
  String get stampCaesura => 'Cesura';

  @override
  String get stampUpbow => 'Arco arriba';

  @override
  String get stampDownbow => 'Arco abajo';

  @override
  String get stampSharp => 'Sostenido';

  @override
  String get stampFlat => 'Bemol';

  @override
  String get stampNatural => 'Becuadro';

  @override
  String get stampTwice => 'Dos veces';

  @override
  String get stampLook => 'Atención';

  @override
  String get stampCircle => 'Rodear';

  @override
  String get stampStar => 'Estrella';

  @override
  String get stampCheck => 'Marca de verificación';

  @override
  String get pagesOwn => 'Márgenes propios para esta página';

  @override
  String get jumpsTitle => 'Saltos';

  @override
  String get jumpsHint =>
      'Un toque en el punto lleva en el escenario al otro lugar, por ejemplo con D.S. o a la coda.';

  @override
  String get jumpAdd => 'Añadir salto';

  @override
  String get jumpRemove => 'Quitar salto';

  @override
  String jumpFromTo(int from, int to) {
    return 'De la página $from a la página $to';
  }

  @override
  String jumpTo(int n) {
    return 'Saltar a la página $n';
  }

  @override
  String get jumpStepFrom => 'Toca el lugar donde empieza el salto.';

  @override
  String get jumpStepTo => 'Ve a la página de destino y toca el lugar.';

  @override
  String get jumpAgain => 'Empezar de nuevo';

  @override
  String get forScoreTitle => 'De forScore';

  @override
  String forScoreSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n canciones reciben título, compositor, tonalidad, duración o etiquetas.',
      one:
          '1 canción recibe título, compositor, tonalidad, duración o etiquetas.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMarks(int n, int books) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n marcadores',
      one: '1 marcador',
    );
    String _temp1 = intl.Intl.pluralLogic(
      books,
      locale: localeName,
      other: '$books archivos',
      one: '1 archivo',
    );
    return '$_temp0 en $_temp1. Después puedes dividirlos en canciones sueltas.';
  }

  @override
  String forScoreSets(int n, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists',
      one: '1 setlist',
    );
    return '$_temp0: $names';
  }

  @override
  String forScoreSetsThere(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists ya existen y se quedan como están.',
      one: '1 setlist ya existe y se queda como está.',
    );
    return '$_temp0';
  }

  @override
  String forScoreMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Faltan $n archivos. Elige también los PDF.',
      one: 'Falta 1 archivo. Elige también los PDF.',
    );
    return '$_temp0';
  }

  @override
  String get forScoreNothing => 'Aquí nada coincide con tus canciones.';

  @override
  String get forScoreTake => 'Aplicar';

  @override
  String get forScoreLeave => 'Omitir';

  @override
  String get forScoreRunning => 'Aplicando…';

  @override
  String get forScoreDone => 'Traído de forScore';

  @override
  String get forScoreFailed => 'No ha funcionado del todo. Inténtalo otra vez.';

  @override
  String get musicNamesSolfege => 'Do Re Mi';

  @override
  String musicNamesEditingSolfege(String letters) {
    return 'Aquí se usan las letras de las notas: $letters.';
  }

  @override
  String get doubtSyllables =>
      'Do Re Mi: los acordes se han pasado a letras (Sol es ahora G).';

  @override
  String get localHere => 'En este dispositivo';

  @override
  String get localHereHint =>
      'Solo para ti, sin sincronizar con otros dispositivos';

  @override
  String get localHint =>
      'El grupo existe solo en este dispositivo. Nadie más lo ve y no llega a tus otros dispositivos, tampoco con la biblioteca privada. «Hacer copia de todo» lo incluye.';

  @override
  String get localIntro =>
      'Ordena tus canciones, setlists y eventos en grupos, por ejemplo uno para cada banda. Para eso no necesitas servidor.';

  @override
  String get localCreate => 'Crear un grupo';

  @override
  String localSetCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n setlists',
      one: '1 setlist',
    );
    return '$_temp0';
  }

  @override
  String localDateCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n fechas',
      one: '1 fecha',
    );
    return '$_temp0';
  }

  @override
  String get localManage => 'Grupos en este dispositivo';

  @override
  String get localSaved => 'Grupos cambiados';

  @override
  String get localAddSongs => 'Añadir canciones';

  @override
  String get localAddSets => 'Añadir setlists';

  @override
  String get localAddDates => 'Añadir eventos y ensayos';

  @override
  String get localNothing => 'En este grupo aún no hay nada aquí.';

  @override
  String get localPickNone => 'No se ha encontrado nada más que añadir.';

  @override
  String get localTakeOut => 'Sacar del grupo';

  @override
  String localTakenOut(String title) {
    return '«$title» ya no está en el grupo.';
  }

  @override
  String localSetSongs(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones de la setlist aún no están en el grupo.',
      one: '1 canción de la setlist aún no está en el grupo.',
    );
    return '$_temp0';
  }

  @override
  String get localSetSongsAdd => 'Añadir también';

  @override
  String localNewSong(String group) {
    return 'Las canciones nuevas van al grupo «$group»';
  }

  @override
  String localNotMine(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n canciones son de grupos en un servidor y se han omitido.',
      one: '1 canción es de un grupo en un servidor y se ha omitido.',
    );
    return '$_temp0';
  }

  @override
  String get localRename => 'Cambiar el nombre del grupo';

  @override
  String get localDelete => 'Eliminar el grupo';

  @override
  String localDeleteTitle(String name) {
    return '¿Eliminar «$name»?';
  }

  @override
  String get localDeleteHint =>
      'Tus canciones, setlists y eventos se conservan.';

  @override
  String get localTransfer => 'Transferir a un servidor';

  @override
  String get localTransferHint => 'Da canciones y setlists a un grupo de allí';

  @override
  String get localTransferTo => '¿A qué grupo?';

  @override
  String get localTransferDo => 'Transferir';

  @override
  String get localTransferStays =>
      'El grupo del servidor recibe copias. Aquí todo queda como está.';

  @override
  String get localTransferDates => 'Los eventos y ensayos no se transfieren.';

  @override
  String get localTransferThere => 'Ya está allí';

  @override
  String get localTransferNoSongs =>
      'En este grupo no puedes compartir canciones.';

  @override
  String get localTransferNoSets => 'En este grupo no puedes crear setlists.';

  @override
  String get localTransferNoServer =>
      'Para eso necesitas un servidor. Tu grupo de aquí se conserva también después.';

  @override
  String get localTransferNoRight =>
      'Aún no puedes dar canciones ni setlists a ningún grupo de tus servidores. Pregunta a sus responsables.';

  @override
  String get localTransferRunning => 'Transfiriendo…';

  @override
  String localTransferDone(String group) {
    return 'Transferido a «$group»';
  }

  @override
  String get localTransferFailed =>
      'No ha salido del todo bien. Inténtalo otra vez: lo que ya está allí no se duplica.';

  @override
  String get helpLocal => 'Grupos solo para ti';

  @override
  String get helpLocal1 =>
      'En Grupos → «En este dispositivo» creas grupos sin servidor y añades canciones, setlists y eventos. Una canción puede estar en varios y sigue estando una sola vez en la biblioteca.';

  @override
  String get helpLocal2 =>
      'Toca «Biblioteca» arriba para ver solo las canciones de un grupo.';

  @override
  String get chordsTitle => 'Acordes';

  @override
  String get chordsHint => 'Consulta posiciones para tu instrumento';

  @override
  String get chordsTabGrip => 'Acorde → posición';

  @override
  String get chordsTabName => 'Posición → acorde';

  @override
  String get chordsKind => 'Tipo';

  @override
  String get chordsMajor => 'Mayor';

  @override
  String get chordsMinor => 'Menor';

  @override
  String get chordsBass => 'Nota del bajo';

  @override
  String get chordsBassRoot => 'Fundamental';

  @override
  String get chordsSet => 'Coloca una posición y aquí aparecerá el acorde.';

  @override
  String get chordsUnknown => 'No hay un nombre de acorde para esto.';

  @override
  String chordsAlso(String names) {
    return 'También posible: $names';
  }

  @override
  String get chordsClear => 'Vaciar';

  @override
  String chordsFrets(int from, int to) {
    return 'Trastes $from a $to';
  }

  @override
  String get chordsDown => 'Un traste más abajo';

  @override
  String get chordsUp => 'Un traste más arriba';

  @override
  String get chordsHintStrings =>
      'Toca las cuerdas. Encima del mástil: cuerda al aire. Lo que no se toca no suena.';

  @override
  String get chordsHintKeys =>
      'Toca todas las notas que suenan juntas. La más grave es la del bajo.';

  @override
  String get chordInstrumentTitle => 'Acordes para tu instrumento';

  @override
  String get chordInstrumentHint =>
      'Toca un acorde en una canción para ver cómo se pone. En el escenario, mantenlo pulsado.';

  @override
  String get chordLeftHanded => 'Para zurdos';

  @override
  String get chordLeftHandedHint =>
      'Dibujos de instrumentos de cuerda en espejo';

  @override
  String get chordAccordion => 'Acordeón (bajos)';

  @override
  String get chordTenorBanjo => 'Banjo tenor';

  @override
  String chordFromCapo(int n) {
    return 'Posición con cejilla en el traste $n, contada desde la cejilla';
  }

  @override
  String get chordSounding =>
      'Este instrumento toca sin cejilla: este es el acorde en sonido real.';

  @override
  String chordNoGrip(String chord) {
    return 'Aquí no hay ninguna posición para $chord.';
  }

  @override
  String chordGripOf(int n, int of) {
    return 'Posición $n de $of';
  }

  @override
  String get chordGripBefore => 'Posición anterior';

  @override
  String get chordGripNext => 'Posición siguiente';

  @override
  String chordNotes(String names) {
    return 'Notas: $names';
  }

  @override
  String get chordListen => 'Escuchar';

  @override
  String get chordBowedHint =>
      'Primera posición. Las líneas son semitonos; los números, dedos.';

  @override
  String get chordBassHint =>
      'Las notas del acorde en esta zona, para tocarlas una tras otra.';

  @override
  String get chordLeftHand =>
      'Cuadrado: mano izquierda. Redondo: mano derecha.';

  @override
  String gripMuted(String string) {
    return 'cuerda $string sin tocar';
  }

  @override
  String gripOpen(String string) {
    return 'cuerda $string al aire';
  }

  @override
  String gripFret(int fret, String string) {
    return 'cuerda $string traste $fret';
  }

  @override
  String buttonCounter(String note) {
    return '$note, contrabajo';
  }

  @override
  String buttonBass(String note) {
    return '$note, bajo';
  }

  @override
  String buttonMajor(String note) {
    return '$note mayor';
  }

  @override
  String buttonMinor(String note) {
    return '$note menor';
  }

  @override
  String buttonSeventh(String note) {
    return '$note séptima';
  }

  @override
  String buttonDiminished(String note) {
    return '$note disminuido';
  }

  @override
  String get helpChords => 'Acordes y posiciones';

  @override
  String get helpChords1 =>
      'Toca un acorde en una canción, en la letra o en la partitura: ves la posición y deslizas para ver otras. En el escenario, mantenlo pulsado.';

  @override
  String get helpChords2 =>
      'En Práctica → «Acordes» consultas cualquier acorde, o colocas una posición y sabes cómo se llama. El instrumento se elige allí o en los ajustes, en «Música».';

  @override
  String get aiSongsTitle => 'Digitalizar canciones con IA';

  @override
  String get aiSongsHint =>
      'Instrucciones para copiar, revisar la respuesta e importarla';

  @override
  String get aiSongsIntro =>
      'Da a una IA de tu elección una partitura y estas instrucciones. Escribirá la canción en un formato que la app lee. Songvelope no envía nada a ninguna IA.';

  @override
  String get aiSongsStep1 => '1. ¿Qué necesitas?';

  @override
  String get aiSongsText => 'Letra con acordes';

  @override
  String get aiSongsNotes => 'Partitura con voces';

  @override
  String get aiSongsScore => 'Partitura completa';

  @override
  String get aiSongsTextHint =>
      'Para hojas de canciones: letra, acordes, estrofas y estribillo (formato ChordPro).';

  @override
  String get aiSongsNotesHint =>
      'Para la mayoría de las partituras: varias voces con letra, acordes y repeticiones (formato ABC). Cabe en un chat.';

  @override
  String get aiSongsScoreHint =>
      'Para partituras complejas, si la IA puede crear archivos (formato MusicXML). Las piezas largas se cortan más a menudo.';

  @override
  String get aiSongsStep2 => '2. Da las instrucciones a la IA';

  @override
  String get aiSongsStep2Hint =>
      'Pega las instrucciones en el chat y adjunta la foto, el escaneo o el PDF. Están en inglés porque estos formatos se describen así en todas partes. La canción conserva su idioma.';

  @override
  String get aiSongsCopy => 'Copiar las instrucciones';

  @override
  String get aiSongsCopied => 'Copiado';

  @override
  String get aiSongsShow => 'Ver las instrucciones';

  @override
  String get aiSongsStep3 => '3. Pega la respuesta';

  @override
  String get aiSongsStep3Hint =>
      'Copia toda la respuesta de la IA. La app busca las canciones y comprueba que todo cuadre. Si has recibido un archivo, impórtalo como cualquier otro.';

  @override
  String get aiSongsPaste => 'Pegar del portapapeles';

  @override
  String get aiSongsAnswer => 'Respuesta de la IA';

  @override
  String get aiSongsNone =>
      'No contiene ninguna canción que la app pueda leer.';

  @override
  String get aiSongsFile => 'Importar un archivo';

  @override
  String get aiSongsUntitled => 'Sin título';

  @override
  String aiSongsBars(int bars) {
    String _temp0 = intl.Intl.pluralLogic(
      bars,
      locale: localeName,
      other: '$bars compases',
      one: '1 compás',
    );
    return '$_temp0';
  }

  @override
  String aiSongsVoices(int voices) {
    String _temp0 = intl.Intl.pluralLogic(
      voices,
      locale: localeName,
      other: '$voices voces',
      one: '1 voz',
    );
    return '$_temp0';
  }

  @override
  String aiSongsSections(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n secciones',
      one: '1 sección',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsFine => 'Todo cuadra';

  @override
  String get aiSongsBroken => 'Ilegible o cortada';

  @override
  String aiSongsProblems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n puntos por revisar',
      one: '1 punto por revisar',
    );
    return '$_temp0';
  }

  @override
  String aiSongsMore(int n) {
    return 'y $n más';
  }

  @override
  String aiSongsAt(int n, String voice) {
    return '$voice, compás $n';
  }

  @override
  String aiFaultLength(String at, String count, String want) {
    return '$at: $count negras en lugar de $want';
  }

  @override
  String aiFaultCount(String count, String voice, String want) {
    return '$voice: $count compases, la voz más larga tiene $want';
  }

  @override
  String aiFaultSyllables(String at, String count, String want) {
    return '$at: $count sílabas para $want notas';
  }

  @override
  String aiFaultWords(String at) {
    return '$at: letra sin notas';
  }

  @override
  String aiFaultSign(String at, String sign) {
    return '$at: «$sign» no se entiende';
  }

  @override
  String aiFaultChord(String sign) {
    return '«$sign» no es un acorde';
  }

  @override
  String get aiSongsFix => 'Copiar los errores para la IA';

  @override
  String get aiSongsFixHint =>
      'Pégalos en el mismo chat y la IA los corregirá. O importa igualmente y cambia esos puntos en el editor.';

  @override
  String aiSongsImport(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Importar $n canciones',
      one: 'Importar la canción',
    );
    return '$_temp0';
  }

  @override
  String get aiSongsCompare =>
      'Compara después la canción con el original: que todo cuadre no significa que cada nota sea correcta.';

  @override
  String get writtenOut => 'Escrita por completo';

  @override
  String get writtenOutHint =>
      'Cada estrofa con sus propias notas, sin signos de repetición';

  @override
  String get writtenOutAlways => 'Escribir siempre la partitura por completo';

  @override
  String get writtenOutAlwaysHint =>
      'Cada estrofa tiene sus propias notas. En una sola canción se cambia en su partitura, en «Vista».';

  @override
  String setHas(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ya está incluida $n veces',
      one: 'Ya está incluida',
    );
    return '$_temp0';
  }

  @override
  String setHasSome(int all, int n) {
    return '$n de $all ya están incluidas';
  }

  @override
  String get trashOwnHint =>
      'Recuperar canciones, setlists y archivos eliminados';

  @override
  String get trashHere => 'En este dispositivo';

  @override
  String get trashHereEmpty => 'No hay nada eliminado aquí.';

  @override
  String get trashKeep => 'Eliminar definitivamente después de';

  @override
  String trashDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get trashNever => 'nunca';

  @override
  String trashLeft(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'quedan $n días',
      one: 'queda 1 día',
      zero: 'se elimina hoy definitivamente',
    );
    return '$_temp0';
  }

  @override
  String get trashForGood => 'Eliminar definitivamente';

  @override
  String trashForGoodText(String name) {
    return '«$name» desaparecerá y no se podrá recuperar.';
  }

  @override
  String get trashEmptyNow => 'Vaciar la papelera';

  @override
  String trashEmptyText(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Se eliminarán $n elementos definitivamente. No se puede deshacer.',
      one: 'Se eliminará 1 elemento definitivamente. No se puede deshacer.',
    );
    return '$_temp0';
  }

  @override
  String trashFileOf(String name) {
    return 'Archivo de «$name»';
  }

  @override
  String get trashServerDays => 'Lo eliminado se queda allí 30 días.';

  @override
  String get trashGroups => 'Papeleras de los grupos';

  @override
  String get patterns => 'Patrones de acordes';

  @override
  String get patternsHint =>
      'Acordes que se repiten en la canción. Aparecen encima y se transportan con ella.';

  @override
  String get patternsShow => 'Mostrar encima de la canción';

  @override
  String get patternName => 'Dónde se toca';

  @override
  String get patternChords => 'Acordes';

  @override
  String get patternAdd => 'Añadir un patrón';

  @override
  String get patternFromOther => 'De otra canción';

  @override
  String get patternsNoOther =>
      'Ninguna otra canción tiene patrones de acordes todavía.';

  @override
  String get patternsFound => 'Encontrados en la canción';

  @override
  String get sectionVerse => 'Estrofa';

  @override
  String get partsMerge => 'Unir con otra voz';

  @override
  String get partsMergeTitle => 'Unir voces';

  @override
  String partsMergeHint(String name) {
    return 'Las dos voces van en un solo pentagrama y las notas iguales aparecen una sola vez. «$name» y la otra voz se quedan como están.';
  }

  @override
  String get partsMergeName => 'Nombre de la nueva voz';

  @override
  String partsMerged(String name) {
    return '«$name» ya está.';
  }

  @override
  String get partsShowOnly => 'Mostrar solo esta';

  @override
  String get trackParts => 'Voces';

  @override
  String get trackTogether => 'Todas en un archivo';

  @override
  String get trackEach => 'Un archivo por voz';

  @override
  String get trackQuiet => 'Las demás voces de fondo, suaves';

  @override
  String trackListenTo(String part) {
    return 'Escuchar $part';
  }

  @override
  String trackShareMany(int n) {
    return 'Compartir $n archivos';
  }

  @override
  String trackMakingOf(int all, int n) {
    return 'Creando el archivo $n de $all …';
  }

  @override
  String get trackSoft => 'otras suaves';

  @override
  String get exportTitle => 'Exportar';

  @override
  String get exportSoundHint => 'Para practicar, también cada voz por separado';

  @override
  String get exportPdf => 'PDF';

  @override
  String get exportPdf2 => 'PDF a dos columnas';

  @override
  String get exportMidi => 'MIDI (acordes)';

  @override
  String get exportMusicXml => 'MusicXML (partitura)';

  @override
  String get exportChordPro => 'ChordPro (letra y acordes)';

  @override
  String get stageListNarrow => 'Mostrar solo los números';

  @override
  String get stageListWide => 'Mostrar los títulos';

  @override
  String get stageListHide => 'Ocultar la setlist';
}
