// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navHome => 'Inicio';

  @override
  String get navMap => 'Mapa';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get homeGreeting => 'Encuentra recursos de salud';

  @override
  String get homeFavorites => 'Tus favoritos';

  @override
  String get homeNoFavorites => 'Aún no tienes favoritos';

  @override
  String get homeNoFavoritesHint =>
      'Agrega favoritos desde el mapa para verlos aquí';

  @override
  String get homeFavoritesSignInTitle => 'Inicia sesión para guardar favoritos';

  @override
  String get homeFavoritesSignInHint =>
      'Inicia sesión para guardar tus centros favoritos.';

  @override
  String get homeRecentlyViewed => 'Vistos recientemente';

  @override
  String get homeNoRecentlyViewed => 'No hay centros vistos recientemente';

  @override
  String get homeNoRecentlyViewedHint =>
      'Toca un centro en el mapa para verlo aquí.';

  @override
  String get mapSearchLocation => 'Ingresa código postal';

  @override
  String get mapSearchResourcesHint => 'Buscar recursos';

  @override
  String get mapAreaLabel => 'Área del mapa';

  @override
  String get mapSearchThisArea => 'Buscar en esta área';

  @override
  String get mapSearching => 'Buscando…';

  @override
  String get mapSwipeUpToView => 'Desliza hacia arriba para ver recursos';

  @override
  String get mapResourcesNearYou => 'Recursos cerca de ti';

  @override
  String get mapNoFacilitiesInArea => 'No hay centros en esta área';

  @override
  String get mapCantFindFacility =>
      '¿No encuentras un centro? Envía una solicitud para agregarlo.';

  @override
  String get mapRequestFacility => 'Solicitar un centro';

  @override
  String get mapLoadFailed =>
      'No se pudieron cargar los centros. Inténtalo de nuevo.';

  @override
  String get mapRetry => 'Reintentar';

  @override
  String get mapUnavailable => 'No se pudo cargar el mapa';

  @override
  String get mapUnavailableDetail =>
      'La lista sigue funcionando. Si tu navegador bloquea Google Maps, permítelo y vuelve a cargar la página.';

  @override
  String get mapBackToList => 'Volver a la lista';

  @override
  String get placeLoadFailed => 'No se pudo cargar este lugar';

  @override
  String get placeNotFound => 'Este lugar no está en Beacon';

  @override
  String get placeNotFoundDetail =>
      'Puede que haya cerrado o que el enlace ya no sea válido.';

  @override
  String get placeNotFoundAction => 'Buscar atención cerca de ti';

  @override
  String get mapInvalidZip => 'Ingresa un código postal de 5 dígitos.';

  @override
  String mapZipNotFound(String zipCode) {
    return 'No encontramos el código postal $zipCode.';
  }

  @override
  String get filterOpenNow => 'Abierto ahora';

  @override
  String get filterFavorites => 'Favoritos';

  @override
  String get filterCategory => 'Categoría';

  @override
  String get filterPreferences => 'Preferencias';

  @override
  String get filterFilters => 'Filtros';

  @override
  String get filterClearAll => 'Borrar todo';

  @override
  String get filterApply => 'Aplicar';

  @override
  String get eligProofOfIncome => 'Comprobante de ingresos';

  @override
  String get eligProofOfResidency => 'Comprobante de domicilio';

  @override
  String get eligInsuranceRequired => 'Seguro médico';

  @override
  String get eligReferralRequired => 'Una referencia médica';

  @override
  String get prefNoProofOfIncome => 'No piden comprobante de ingresos';

  @override
  String get prefNoProofOfAddress => 'No piden comprobante de domicilio';

  @override
  String get prefNoInsurance => 'No piden seguro médico';

  @override
  String get prefNoReferral => 'No piden una referencia médica';

  @override
  String get prefAcceptsMedicaid => 'Aceptan Medicaid';

  @override
  String get prefAcceptsWalkIns => 'Atienden sin cita';

  @override
  String get prefAppointmentOnly => 'Requieren cita';

  @override
  String get prefOpenToImmigrants => 'Atienden a inmigrantes';

  @override
  String get prefFreeServices => 'Ofrecen servicios gratuitos';

  @override
  String get prefSlidingScale => 'Cobran según tus ingresos';

  @override
  String get prefOtherLanguages => 'Atienden a personas que no hablan inglés';

  @override
  String get prefTelehealth => 'Ofrecen telemedicina';

  @override
  String get prefWheelchairAccessible => 'Son accesibles en silla de ruedas';

  @override
  String get prefServesOutsideArea => 'Atienden a personas de fuera de su zona';

  @override
  String get cardHours => 'Horario';

  @override
  String get cardServices => 'Servicios';

  @override
  String get cardServicesAiDisclaimer =>
      'Resumen escrito por IA. Puede contener errores.';

  @override
  String get cardAtAGlance => 'De un vistazo';

  @override
  String get cardContactForHours =>
      'Contacta al centro para conocer el horario';

  @override
  String get cardOpen247 => 'Abierto 24/7';

  @override
  String get cardAddressNotAvailable =>
      'La dirección de este centro no está disponible';

  @override
  String get chipWalkIns => 'Sin cita';

  @override
  String get chipFree => 'Servicios gratuitos disponibles';

  @override
  String get chipTelehealth => 'Telemedicina';

  @override
  String get chipAccessible => 'Accesible';

  @override
  String get chipSlidingScale => 'Tarifa variable';

  @override
  String get chipOtherLanguages => 'Otros idiomas';

  @override
  String get ratingAlreadyRated =>
      'Ya calificaste este centro — actualízalo abajo.';

  @override
  String get ratingDateVisited => 'Fecha de visita';

  @override
  String get ratingRemove => 'Eliminar';

  @override
  String get ratingSubmit => 'Enviar';

  @override
  String get ratingUpdate => 'Actualizar';

  @override
  String get ratingThanks => '¡Gracias por tu calificación!';

  @override
  String get ratingUpdated => 'Calificación actualizada.';

  @override
  String get ratingRemoved => 'Calificación eliminada.';

  @override
  String get ratingSendFailed =>
      'No se pudo enviar la calificación. Inténtalo de nuevo.';

  @override
  String get ratingRemoveFailed =>
      'No se pudo eliminar la calificación. Inténtalo de nuevo.';

  @override
  String get ratingSignInRequired => 'Inicia sesión para calificar un centro.';

  @override
  String get requestDialogTitle => 'Solicitar un centro';

  @override
  String get requestDialogIntro =>
      'Cuéntanos sobre un centro que nos falte y nuestro equipo lo revisará.';

  @override
  String get requestFieldName => 'Nombre del centro *';

  @override
  String get requestFieldNameError => 'Ingresa el nombre del centro';

  @override
  String get requestSubmitted =>
      'Solicitud enviada — la revisaremos pronto. ¡Gracias!';

  @override
  String get requestSubmitFailed =>
      'No se pudo enviar la solicitud. Inténtalo de nuevo.';

  @override
  String get requestSignInRequired =>
      'Inicia sesión para enviar una solicitud.';

  @override
  String get settingsYourRatings => 'Tus calificaciones';

  @override
  String get settingsYourRequests => 'Tus solicitudes';

  @override
  String get settingsDirectionsApp => 'App de direcciones';

  @override
  String get settingsAskEachTime => 'Preguntar cada vez';

  @override
  String get settingsSignInHint =>
      'Inicia sesión para guardar favoritos y usarlos en cualquier dispositivo.';

  @override
  String get settingsZipUpdated => 'Código postal actualizado';

  @override
  String get settingsUpdateZipTitle => 'Actualizar código postal';

  @override
  String get settingsZipValidation => 'Ingresa un código postal de 5 dígitos.';

  @override
  String get settingsZipNotFoundError =>
      'No se encontró ese código postal. Si es de un apartado postal, prueba con el de una dirección cercana.';

  @override
  String get settingsZipCheckFailed =>
      'No se pudo buscar ese código postal. Revisa el número y tu conexión, e inténtalo de nuevo.';

  @override
  String get commonCheckConnection =>
      'Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get commonTooManySearches =>
      'Demasiadas búsquedas en poco tiempo. Espera un minuto e inténtalo de nuevo.';

  @override
  String get homeFavoritesLoadFailed => 'No se pudieron cargar tus favoritos';

  @override
  String get ratingsLoadFailed => 'No se pudieron cargar tus calificaciones';

  @override
  String get requestsLoadFailed => 'No se pudieron cargar tus solicitudes';

  @override
  String get requestStatusPending => 'Pendiente';

  @override
  String get requestStatusApproved => 'Aprobada';

  @override
  String get requestStatusRejected => 'No aprobada';

  @override
  String get requestEditTitle => 'Editar solicitud';

  @override
  String get requestEditIntro =>
      'Puedes cambiar esta solicitud hasta que nuestro equipo la revise.';

  @override
  String get requestEditSaved => 'Cambios guardados. Los revisaremos pronto.';

  @override
  String get requestEditFailed =>
      'No se pudieron guardar tus cambios. Inténtalo de nuevo.';

  @override
  String get requestWithdraw => 'Retirar';

  @override
  String get requestWithdrawTitle => '¿Retirar esta solicitud?';

  @override
  String get requestWithdrawBody =>
      'Nuestro equipo no la revisará. Puedes enviar otra cuando quieras.';

  @override
  String get requestWithdrawn => 'Solicitud retirada.';

  @override
  String get requestWithdrawFailed =>
      'No se pudo retirar tu solicitud. Inténtalo de nuevo.';

  @override
  String get requestNoLongerPending =>
      'Esta solicitud ya no está pendiente, así que no se puede cambiar.';

  @override
  String get requestBeingChecked =>
      'Estamos comprobando esta solicitud en este momento. Inténtalo de nuevo en unos minutos.';

  @override
  String get requestStatusWithdrawn => 'Retirada';

  @override
  String get locationNotFound =>
      'No se pudo encontrar tu ubicación. Inténtalo de nuevo o usa un código postal.';

  @override
  String get ratingsEmptyTitle => 'Aún no has calificado ningún centro.';

  @override
  String get ratingsEmptyHint =>
      'Califica un centro desde el mapa o desde Vistos recientemente en Inicio. Tus calificaciones aparecerán aquí.';

  @override
  String ratingsVisitedOn(String date) {
    return 'Visitado el $date';
  }

  @override
  String get requestsEmptyTitle => 'Aún no hay solicitudes';

  @override
  String get requestsEmptyHint =>
      '¿Conoces un centro que nos falte? Envía una solicitud y la revisaremos.';

  @override
  String get directionsOpenWith => 'Abrir direcciones con';

  @override
  String get directionsChangeLater => 'Puedes cambiarlo después en Ajustes.';

  @override
  String get directionsOpenFailed => 'No se pudieron abrir las direcciones.';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsAccount => 'Cuenta';

  @override
  String get settingsApp => 'Aplicación';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsAppearance => 'Apariencia';

  @override
  String get settingsZipCode => 'Código postal';

  @override
  String get settingsAbout => 'Acerca de';

  @override
  String get settingsPrivacyPolicy => 'Política de privacidad';

  @override
  String get settingsTermsOfService => 'Términos de servicio';

  @override
  String get settingsSignOut => 'Cerrar sesión';

  @override
  String get settingsSignOutConfirm =>
      'Tus favoritos y ajustes se quedan en tu cuenta. Se quitarán de este teléfono.';

  @override
  String get settingsDeleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountBody =>
      'Esto elimina permanentemente tu cuenta, tus favoritos guardados, tus respuestas de elegibilidad y tu configuración. Las valoraciones y correcciones que enviaste permanecen en el directorio, pero ya no estarán vinculadas a ti. Esta acción no se puede deshacer.';

  @override
  String get deleteAccountConfirm => 'Eliminar cuenta';

  @override
  String get deleteAccountInProgress => 'Eliminando tu cuenta…';

  @override
  String get deleteAccountSuccess => 'Tu cuenta ha sido eliminada';

  @override
  String get deleteAccountFailed =>
      'No se pudo eliminar tu cuenta. Inténtalo de nuevo.';

  @override
  String coverageNotice(String states) {
    return 'Beacon muestra actualmente centros en $states. Estamos añadiendo más estados con el tiempo.';
  }

  @override
  String get profileTitle => 'Perfil';

  @override
  String get authContinueWithGoogle => 'Continuar con Google';

  @override
  String get authContinueWithApple => 'Continuar con Apple';

  @override
  String get authContinueAsGuest => 'Continuar como invitado';

  @override
  String get authOr => 'o';

  @override
  String get authTermsPrefix => 'Al continuar, aceptas nuestros ';

  @override
  String get authTermsOfService => 'Términos de servicio';

  @override
  String get authAnd => ' y ';

  @override
  String get authPrivacyPolicy => 'Política de privacidad';

  @override
  String get authSelectLanguage => 'Seleccionar un idioma';

  @override
  String get authSignInPromptTitle => 'Inicia sesión para usar esta función';

  @override
  String get authSignInPromptBody =>
      'Inicia sesión para guardar favoritos y calificar lugares.';

  @override
  String get authSignInError => 'Error al iniciar sesión. Inténtalo de nuevo.';

  @override
  String get authNoGoogleAccount =>
      'No hay ninguna cuenta de Google en este teléfono. Agrega una en Ajustes y vuelve a intentarlo.';

  @override
  String get authAppleUnavailable =>
      'No se pudo completar el inicio de sesión con Apple. Comprueba que este iPhone tenga una cuenta de Apple en Ajustes y vuelve a intentarlo.';

  @override
  String get authServerUnreachable =>
      'No se pudo conectar con Beacon. Revisa tu conexión o inténtalo de nuevo en unos minutos.';

  @override
  String get authGoogleUnavailable =>
      'Este iPhone no pudo abrir la página de inicio de sesión de Google. Es posible que Safari esté restringido en Ajustes. También puedes continuar como invitado.';

  @override
  String get locationChoiceTitle => '¿Cómo quieres encontrar recursos?';

  @override
  String get locationChoiceSubtitle =>
      'Usaremos esto para mostrarte recursos cercanos.';

  @override
  String get locationChoiceUseLocation => 'Usar mi ubicación';

  @override
  String get locationChoiceUseLocationDesc =>
      'Lo más preciso. Te pediremos permiso a continuación.';

  @override
  String get locationChoiceEnterZip => 'Ingresar un código postal';

  @override
  String get locationChoiceEnterZipDesc =>
      'Busca en una zona sin compartir tu ubicación.';

  @override
  String get locationCurrentLocation => 'Ubicación actual';

  @override
  String get locationPermissionDenied =>
      'El acceso a la ubicación está desactivado. Actívalo para Beacon en los ajustes de tu teléfono.';

  @override
  String get locationPermissionDeniedTitle =>
      'Se necesita acceso a la ubicación';

  @override
  String get locationPermissionDeniedBody =>
      'Para buscar por tu ubicación, activa el acceso a la ubicación para Beacon en los ajustes de tu teléfono.';

  @override
  String get locationUseMyLocationTooltip => 'Usar mi ubicación';

  @override
  String get settingsUseMyLocation => 'Usar mi ubicación';

  @override
  String get settingsUseMyLocationDesc => 'En lugar de un código postal';

  @override
  String get settingsSignOutSuccess => 'Sesión cerrada';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get navProfile => 'Perfil';

  @override
  String get profileSignedIn => 'Sesión iniciada';

  @override
  String profileSignedInThrough(String provider) {
    return 'Sesión iniciada con $provider';
  }

  @override
  String get commonSave => 'Guardar';

  @override
  String get homeCategoryHealthCare => 'Atención médica';

  @override
  String get homeCategoryMentalHealth => 'Salud mental y recuperación';

  @override
  String get homeCategoryHousing => 'Vivienda y refugio';

  @override
  String get homeCategoryBasicNeeds => 'Alimentos y artículos esenciales';

  @override
  String get homeCategoryFamilyCommunity => 'Familia y comunidad';

  @override
  String get homeCategoryMoneyJobsLegal => 'Dinero, empleo y ayuda legal';

  @override
  String get categoryChipMedicalClinic => 'Clínicas médicas';

  @override
  String get categoryChipHospital => 'Hospitales';

  @override
  String get categoryChipDentalVision => 'Dental y visión';

  @override
  String get categoryChipHomeCare => 'Atención en casa y hospicio';

  @override
  String get categoryChipMentalHealthCare => 'Atención de salud mental';

  @override
  String get categoryChipCrisis => 'Apoyo en crisis';

  @override
  String get categoryChipAddiction => 'Tratamiento de adicciones';

  @override
  String get categoryChipRecovery => 'Hogares de vida sobria';

  @override
  String get categoryChipEmergencyShelter => 'Refugios de emergencia';

  @override
  String get categoryChipAbuseShelter => 'Refugios para violencia doméstica';

  @override
  String get categoryChipTransitionalHousing => 'Vivienda de transición';

  @override
  String get categoryChipAffordableHousing => 'Vivienda asequible';

  @override
  String get categoryChipFoodPantry => 'Despensas de alimentos';

  @override
  String get categoryChipMeals => 'Comidas gratis';

  @override
  String get categoryChipEssentials => 'Ropa y artículos del hogar';

  @override
  String get categoryChipBabySupplies => 'Artículos para bebés';

  @override
  String get categoryChipLegal => 'Asistencia legal';

  @override
  String get categoryChipJobsEducation => 'Empleo y educación';

  @override
  String get categoryChipFinancialSupport => 'Ayuda financiera';

  @override
  String get categoryChipTransportation => 'Traslados y transporte';

  @override
  String get categoryChipChildrenFamilies => 'Niños y familias';

  @override
  String get categoryChipDisability =>
      'Servicios para personas con discapacidad';

  @override
  String get categoryChipSeniors => 'Personas mayores';

  @override
  String get categoryChipVeterans => 'Veteranos';

  @override
  String get commonLinkFailed => 'No se pudo abrir el enlace.';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingTagline =>
      'Encuentra recursos gratuitos y de bajo costo cerca de ti.';

  @override
  String get zipEntryTitle => '¿Cuál es tu código postal?';

  @override
  String get zipEntrySubtitle =>
      'Lo usaremos para mostrarte recursos cercanos.';

  @override
  String get zipEntryInvalid => 'Ingresa un código postal de 5 dígitos.';

  @override
  String get requestFieldWebsite => 'Sitio web del centro *';

  @override
  String get requestFieldWebsiteError => 'Ingresa el sitio web del centro';

  @override
  String get correctionDialogTitle => 'Enviar correcciones';

  @override
  String get correctionDialogIntro =>
      'Corrige lo que esté mal y nuestro equipo lo revisará.';

  @override
  String get correctionFieldName => 'Nombre';

  @override
  String get correctionFieldWebsite => 'Sitio web';

  @override
  String get correctionFieldPhone => 'Teléfono';

  @override
  String get correctionFieldHours => 'Horario';

  @override
  String get correctionFieldAddress => 'Dirección';

  @override
  String get correctionSubmitted =>
      'Corrección enviada — la revisaremos. ¡Gracias!';

  @override
  String get correctionSubmitFailed =>
      'No se pudo enviar la corrección. Inténtalo de nuevo.';

  @override
  String get requestTypeNew => 'Centro nuevo';

  @override
  String get requestTypeCorrection => 'Corrección';

  @override
  String get cardRatePromptLead => '¿Ya lo visitaste? ';

  @override
  String get cardRatePromptAction => 'Califica tu experiencia';

  @override
  String get cardCorrectionPromptLead => '¿Información incorrecta? ';

  @override
  String get cardCorrectionPromptAction => 'Envía correcciones aquí';

  @override
  String zipOutsideCoverage(String states) {
    return 'Beacon aún no está disponible en esa zona. Por ahora cubre $states.';
  }

  @override
  String stateName(String code) {
    String _temp0 = intl.Intl.selectLogic(
      code,
      {
        'AL': 'Alabama',
        'AK': 'Alaska',
        'AZ': 'Arizona',
        'AR': 'Arkansas',
        'CA': 'California',
        'CO': 'Colorado',
        'CT': 'Connecticut',
        'DE': 'Delaware',
        'DC': 'Washington D. C.',
        'FL': 'Florida',
        'GA': 'Georgia',
        'GU': 'Guam',
        'HI': 'Hawái',
        'ID': 'Idaho',
        'IL': 'Illinois',
        'IN': 'Indiana',
        'IA': 'Iowa',
        'KS': 'Kansas',
        'KY': 'Kentucky',
        'LA': 'Luisiana',
        'ME': 'Maine',
        'MD': 'Maryland',
        'MA': 'Massachusetts',
        'MI': 'Míchigan',
        'MN': 'Minnesota',
        'MS': 'Misisipi',
        'MO': 'Misuri',
        'MT': 'Montana',
        'NE': 'Nebraska',
        'NV': 'Nevada',
        'NH': 'Nuevo Hampshire',
        'NJ': 'Nueva Jersey',
        'NM': 'Nuevo México',
        'NY': 'Nueva York',
        'NC': 'Carolina del Norte',
        'ND': 'Dakota del Norte',
        'OH': 'Ohio',
        'OK': 'Oklahoma',
        'OR': 'Oregón',
        'PA': 'Pensilvania',
        'PR': 'Puerto Rico',
        'RI': 'Rhode Island',
        'SC': 'Carolina del Sur',
        'SD': 'Dakota del Sur',
        'TN': 'Tennessee',
        'TX': 'Texas',
        'UT': 'Utah',
        'VT': 'Vermont',
        'VA': 'Virginia',
        'VI': 'Islas Vírgenes de EE. UU.',
        'WA': 'Washington',
        'WV': 'Virginia Occidental',
        'WI': 'Wisconsin',
        'WY': 'Wyoming',
        'other': '$code',
      },
    );
    return '$_temp0';
  }

  @override
  String listTwo(String first, String second) {
    return '$first y $second';
  }

  @override
  String listTwoBeforeI(String first, String second) {
    return '$first e $second';
  }

  @override
  String listMany(String rest, String last) {
    return '$rest y $last';
  }

  @override
  String listManyBeforeI(String rest, String last) {
    return '$rest e $last';
  }

  @override
  String get listSeparator => ', ';

  @override
  String mapResourcesInView(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recursos en esta zona',
      one: '1 recurso en esta zona',
    );
    return '$_temp0';
  }

  @override
  String mapSearchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '1 resultado',
    );
    return '$_temp0';
  }

  @override
  String get mapNothingInView => 'Nada en esta parte del mapa';

  @override
  String get mapNothingInViewHint => 'Aleja o mueve el mapa para ver más.';

  @override
  String get chipMedicaid => 'Medicaid';

  @override
  String get cardIncomeLimit => 'Límite de ingresos';

  @override
  String get cardServiceArea => 'Área de servicio';

  @override
  String get labelSeparator => ': ';

  @override
  String get correctionFieldClosed => 'Cerrado permanentemente';

  @override
  String get correctionFieldClosedHint =>
      'Actívalo si el lugar cerró definitivamente.';

  @override
  String get requestTypeClosure => 'Cierre reportado';

  @override
  String get homeOpenMap => 'Abrir mapa';

  @override
  String filterShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ver $count resultados',
      one: 'Ver 1 resultado',
      zero: 'Sin resultados',
    );
    return '$_temp0';
  }

  @override
  String get filterOnlyShowPlacesThat => 'Mostrar solo lugares que';

  @override
  String get filterUnconfirmedHint =>
      'Los lugares de los que no estamos seguros también aparecen, con la nota \"Sin confirmar\".';

  @override
  String get filterClose => 'Cerrar filtros';

  @override
  String filterCategoriesSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categorías',
      one: '1 categoría',
    );
    return '$_temp0';
  }

  @override
  String get cardDirections => 'Cómo llegar';

  @override
  String get cardCall => 'Llamar';

  @override
  String cardCallNumber(String phone) {
    return 'Llamar al $phone';
  }

  @override
  String get cardWebsite => 'Sitio web';

  @override
  String get cardShare => 'Compartir';

  @override
  String get shareCopied => 'Datos del lugar copiados';

  @override
  String get shareFailed => 'No se pudo compartir. Inténtalo de nuevo.';

  @override
  String cardSave(String name) {
    return 'Guardar $name';
  }

  @override
  String cardUnsave(String name) {
    return 'Quitar $name de favoritos';
  }

  @override
  String get cardShowDetails => 'Ver detalles';

  @override
  String get cardHideDetails => 'Ocultar detalles';

  @override
  String get eligProofOfIncomeHint =>
      'Recibo de sueldo, declaración de impuestos o carta de beneficios';

  @override
  String get eligProofOfResidencyHint =>
      'Identificación, contrato de alquiler o factura de servicios';

  @override
  String get authTermsSuffix => '.';

  @override
  String authLanguageButton(String language) {
    return 'Idioma: $language. Cambiar idioma';
  }

  @override
  String get zipEntryHelper => '5 dígitos';

  @override
  String get zipEntryLocationOff =>
      'El acceso a la ubicación está desactivado; ingresa un código postal.';

  @override
  String get settingsSignOutTitle => '¿Cerrar sesión?';

  @override
  String settingsVersionFooter(String version) {
    return 'Beacon $version';
  }

  @override
  String get settingsAccessibility => 'Accesibilidad';

  @override
  String get settingsMapAsList => 'Abrir el mapa como lista';

  @override
  String get settingsMapAsListDesc =>
      'La pestaña Mapa se abre con la lista arriba, para lectores de pantalla';

  @override
  String get settingsLargerPins => 'Marcadores más grandes';

  @override
  String get settingsLargerPinsDesc =>
      'Marcadores y nombres más grandes en el mapa';

  @override
  String get settingsAppearanceSystem => 'Igual que el dispositivo';

  @override
  String get settingsAppearanceLight => 'Claro';

  @override
  String get settingsAppearanceDark => 'Oscuro';

  @override
  String get commonNotSet => 'Sin definir';

  @override
  String get brandTagline => 'Atención médica más llevadera.';

  @override
  String get cardHoursClosed => 'Cerrado';

  @override
  String get cardHoursUnknown => 'Sin datos';

  @override
  String cardLastUpdated(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat('MM/dd/yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Última actualización: $dateString';
  }

  @override
  String get cardCopyAddress => 'Copiar dirección';

  @override
  String get cardAddressCopied => 'Dirección copiada';

  @override
  String get visitTitle => 'Antes de ir';

  @override
  String get visitNotNeeded => 'No necesitas';

  @override
  String get visitNeeded => 'Necesitarás';

  @override
  String get visitCost => 'Costo';

  @override
  String get visitGoodToKnow => 'Información útil';

  @override
  String get visitAppointment => 'Una cita';

  @override
  String get visitAppointmentHint => 'Pídela antes de ir';

  @override
  String get visitWalkIn => 'Una cita. Puedes ir sin ella.';

  @override
  String get visitMedicaid => 'Aceptan Medicaid';

  @override
  String get visitSlidingScaleHint => 'Lo que pagas depende de tus ingresos';

  @override
  String get visitNothingKnown => 'Todavía no tenemos esta información.';

  @override
  String get visitNotSure => '¿No sabes si es para ti?';

  @override
  String get visitCallAndAsk => 'Llama y pregunta';

  @override
  String get visitCheckWebsite => 'Consulta su sitio web';

  @override
  String get cardViewMoreDetails => 'Ver más detalles';

  @override
  String get factFreeServices => 'Servicios gratis';

  @override
  String factNotConfirmed(String facts) {
    return 'Sin confirmar: $facts';
  }

  @override
  String get factServesImmigrants => 'Atiende a inmigrantes';

  @override
  String get factServesOutsideArea => 'Atiende a personas de fuera de su zona';

  @override
  String get visitWhoFor => 'Para quién es';

  @override
  String get factWalkIn => 'Sin cita';

  @override
  String get factByAppointment => 'Con cita';

  @override
  String get statusOpen => 'Abierto';

  @override
  String get statusOpenAllDay => 'Abierto las 24 horas';

  @override
  String get statusClosed => 'Cerrado';

  @override
  String factBringPapers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lleva $count documentos',
      one: 'Lleva 1 documento',
    );
    return '$_temp0';
  }

  @override
  String distanceMiles(String miles) {
    return '$miles mi';
  }

  @override
  String statusOpenUntil(String time) {
    return 'Abierto hasta: $time';
  }

  @override
  String statusOpens(String time) {
    return 'Abre: $time';
  }

  @override
  String statusOpensDay(String day, String time) {
    return 'Abre $day: $time';
  }

  @override
  String get statusTemporarilyClosed => 'Cerrado temporalmente';

  @override
  String statusTemporarilyClosedUntil(String date) {
    return 'Cerrado temporalmente, reabre el $date';
  }

  @override
  String get statusPermanentlyClosed => 'Cerrado permanentemente';

  @override
  String get closureTemporaryHint => 'Confirma con ellos antes de ir.';

  @override
  String get closurePermanentHint =>
      'Este centro cerró para siempre. Busca otro lugar en el mapa.';

  @override
  String get manageFacilities => 'Tus centros';

  @override
  String get manageTeam => 'Equipo de Beacon';

  @override
  String get manageAccessFailed =>
      'No se pudo comprobar qué centros administras';

  @override
  String manageWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en espera de revisión',
      one: '1 en espera de revisión',
    );
    return '$_temp0';
  }

  @override
  String get manageNotYours => 'No administras este centro';

  @override
  String get manageNotYoursHint =>
      'Si trabajas ahí y deberías poder editarlo, comunícate con Beacon.';

  @override
  String get manageLoadFailed => 'No se pudo cargar este centro';

  @override
  String managePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas administran esta ficha',
      one: 'Solo tú administras esta ficha',
    );
    return '$_temp0';
  }

  @override
  String get managePublicPage => 'Ver página pública';

  @override
  String get manageEditListing => 'Editar ficha';

  @override
  String get manageEditIntro =>
      'Esto es lo que ven los visitantes. Guarda tus cambios y, al terminar, envíalos todos abajo. Beacon revisa cada cambio antes de mostrarlo.';

  @override
  String get manageToCheck => 'Por comprobar';

  @override
  String get manageStillRight => '¿Sigue siendo correcto todo en tu ficha?';

  @override
  String get manageStillRightYes => 'Sí, todo correcto';

  @override
  String get manageConfirmed => '¡Gracias! Tu ficha está confirmada.';

  @override
  String manageLastConfirmed(String date) {
    return 'Última confirmación: $date';
  }

  @override
  String get manageNothingToCheck => 'Nada por comprobar por ahora.';

  @override
  String get manageEdit => 'Editar';

  @override
  String manageEditPart(String part) {
    return 'Editar: $part';
  }

  @override
  String get manageAnswer => 'Responder';

  @override
  String get manageAdd => 'Añadir';

  @override
  String manageAddTo(String part) {
    return 'Añadir: $part';
  }

  @override
  String get manageWaiting => 'En espera de revisión de Beacon';

  @override
  String manageWaitingValue(String value) {
    return 'En espera de revisión: $value';
  }

  @override
  String manageSentOn(String date) {
    return 'Enviado el $date';
  }

  @override
  String get manageTakeBack => 'Retirar';

  @override
  String manageTakeBackEdit(String part) {
    return 'Retirar: $part';
  }

  @override
  String get manageTakenBack => 'Cambio retirado.';

  @override
  String get manageTakeBackLate => 'Beacon ya revisó este cambio.';

  @override
  String get manageDecided => 'Revisados recientemente';

  @override
  String manageBeaconNote(String note) {
    return 'Beacon: $note';
  }

  @override
  String get editStatusPending => 'Pendiente';

  @override
  String get editStatusApproved => 'Aprobado';

  @override
  String get editStatusDeclined => 'Rechazado';

  @override
  String get manageClosureHint =>
      'Los visitantes lo verán en tu ficha cuando Beacon lo apruebe.';

  @override
  String get manageClosureNone => 'Abierto como siempre';

  @override
  String get manageReopens => 'Fecha de reapertura';

  @override
  String get manageReopensHint =>
      'Tu ficha vuelve a la normalidad ese día. Déjala en blanco si aún no la sabes.';

  @override
  String get manageReopensClear => 'Borrar la fecha de reapertura';

  @override
  String get managePermanentHint => 'Beacon quitará la ficha del mapa.';

  @override
  String get managePartStatus => 'Abierto o cerrado';

  @override
  String get managePartContact => 'Teléfono y sitio web';

  @override
  String get managePartAccess => 'Idioma y accesibilidad';

  @override
  String get manageAges => 'Edades atendidas';

  @override
  String get manageAskWalkIn => '¿Se puede llegar sin cita?';

  @override
  String get manageAskAppointment => '¿Se necesita cita?';

  @override
  String get manageAskReferral => '¿Se necesita referencia médica?';

  @override
  String get manageAskProofOfAddress =>
      '¿Se necesita comprobante de domicilio?';

  @override
  String get manageAskProofOfIncome => '¿Se necesita comprobante de ingresos?';

  @override
  String get manageAskInsurance => '¿Se necesita seguro médico?';

  @override
  String get manageAskFree => '¿Ofrecen servicios gratuitos?';

  @override
  String get manageAskSlidingScale => '¿El precio depende de los ingresos?';

  @override
  String get manageAskMedicaid => '¿Aceptan Medicaid?';

  @override
  String get manageAskLanguages => '¿Atienden en otros idiomas?';

  @override
  String get manageAskTelehealth => '¿Ofrecen telesalud?';

  @override
  String get manageAskWheelchair =>
      '¿El edificio es accesible en silla de ruedas?';

  @override
  String get answerYes => 'Sí';

  @override
  String get answerNo => 'No';

  @override
  String get answerByAppointment => 'No, con cita';

  @override
  String get answerNone => 'Sin respuesta';

  @override
  String get manageNotListed => 'Sin datos';

  @override
  String get manageStreet => 'Calle y número';

  @override
  String get manageCity => 'Ciudad';

  @override
  String get manageState => 'Estado';

  @override
  String get manageZip => 'Código postal';

  @override
  String get manageAddressHint =>
      '¿Se mudan a otro estado? Comunícate con Beacon.';

  @override
  String get manageRequired => 'Completa este campo';

  @override
  String get managePhoneInvalid =>
      'Escribe un teléfono de 10 dígitos, como 312-555-0100';

  @override
  String get manageWebsiteInvalid =>
      'Escribe una dirección web, como example.org';

  @override
  String get manageZipInvalid => 'Escribe un código postal de 5 dígitos';

  @override
  String manageHoursOpens(String day) {
    return '$day, abre';
  }

  @override
  String manageHoursCloses(String day) {
    return '$day, cierra';
  }

  @override
  String get manageHoursAdd => 'Añadir más horas';

  @override
  String manageHoursAddOn(String day) {
    return '$day: añadir más horas';
  }

  @override
  String manageHoursRemove(String day, String hours) {
    return '$day: quitar $hours';
  }

  @override
  String get manageHoursNote => 'Nota, como \"solo el 1.º y el 3.º\"';

  @override
  String get manageHoursCopy => 'Usar el horario del lunes hasta el viernes';

  @override
  String manageHoursOfDay(String day) {
    return 'Horario del $day';
  }

  @override
  String get manageSave => 'Guardar cambios';

  @override
  String manageUnsentValue(String value) {
    return 'Sin enviar: $value';
  }

  @override
  String manageUnsentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios listos para enviar',
      one: '1 cambio listo para enviar',
    );
    return '$_temp0';
  }

  @override
  String get manageUnsentHint =>
      'Se guardan en este dispositivo hasta que los envíes o cierres sesión.';

  @override
  String get manageSubmitTitle => '¿Enviar estos cambios?';

  @override
  String get manageSubmitBody =>
      'Beacon revisa cada uno antes de que lo vean los visitantes.';

  @override
  String get manageSubmit => 'Enviar';

  @override
  String manageRemoveChange(String part) {
    return 'Quitar cambio: $part';
  }

  @override
  String get manageSend => 'Enviar a revisión';

  @override
  String get manageSent =>
      'Enviado a Beacon. Los visitantes lo verán cuando se apruebe.';

  @override
  String get manageUnchanged =>
      'No hay nada nuevo que revisar. Tu ficha queda como está.';

  @override
  String get manageFailed =>
      'No funcionó. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get reviewTitle => 'Cambios por revisar';

  @override
  String reviewOldestFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en espera, primero los más antiguos',
      one: '1 en espera',
    );
    return '$_temp0';
  }

  @override
  String get reviewWaiting => 'En espera';

  @override
  String get reviewDone => 'Revisados';

  @override
  String get reviewNone => 'Nada por revisar';

  @override
  String get reviewNoneHint =>
      'Aquí aparecen los cambios nuevos de los administradores de centros.';

  @override
  String get reviewNoneDone => 'Aún no hay cambios revisados';

  @override
  String get reviewLoadFailed => 'No se pudieron cargar los cambios';

  @override
  String get reviewNotTeam => 'Esta página es para el equipo de Beacon';

  @override
  String get reviewNotTeamHint => 'Tu cuenta no tiene acceso.';

  @override
  String reviewSentBy(String date, String sender) {
    return 'Enviado el $date por $sender';
  }

  @override
  String get reviewSenderUnknown => 'un administrador';

  @override
  String get reviewNow => 'En la ficha ahora';

  @override
  String get reviewBefore => 'Antes';

  @override
  String get reviewTheirs => 'Su cambio';

  @override
  String get reviewUnusual =>
      'Tiene acentos o caracteres poco comunes. Léelo con atención.';

  @override
  String get reviewContact => 'Tiene un teléfono o un enlace en el texto.';

  @override
  String get reviewOwn =>
      'Tú enviaste este cambio, así que debe revisarlo otra persona del equipo.';

  @override
  String reviewApprove(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aprobar $count',
      one: 'Aprobar',
    );
    return '$_temp0';
  }

  @override
  String reviewDecline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rechazar $count',
      one: 'Rechazar',
    );
    return '$_temp0';
  }

  @override
  String reviewDeclineTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Rechazar $count cambios?',
      one: '¿Rechazar este cambio?',
    );
    return '$_temp0';
  }

  @override
  String get reviewDeclineNote => '¿Por qué? La persona lo verá.';

  @override
  String get reviewApproved => 'Aprobado. Los visitantes ya lo ven.';

  @override
  String get reviewDeclined => 'Rechazado.';

  @override
  String get reviewChanged =>
      'La ficha cambió mientras tanto. Vuelve a revisarla.';

  @override
  String get reviewGone => 'Este cambio ya se revisó o se retiró.';

  @override
  String get reviewSenderGone =>
      'Quien lo envió ya no administra este centro. Solo puedes rechazarlo.';

  @override
  String reviewReviewedBy(String date, String reviewer) {
    return 'Revisado el $date por $reviewer';
  }

  @override
  String get reviewPinTitle => '¿Dónde queda la nueva dirección?';

  @override
  String get reviewPinHint =>
      'Mueve el mapa hasta que el marcador quede sobre el edificio.';

  @override
  String get reviewPinApprove => 'Aprobar con este marcador';

  @override
  String get reviewConfirmTitle => '¿Actualizar la ficha?';

  @override
  String get reviewConfirmBody =>
      'Los visitantes lo verán de inmediato. No se puede deshacer, así que revísalo una vez más.';

  @override
  String get reviewConfirmYes => 'Actualizar ficha';

  @override
  String reviewValueNow(String value) {
    return 'Ahora: $value';
  }

  @override
  String reviewValueNew(String value) {
    return 'Nuevo: $value';
  }

  @override
  String get accessAskLead => '¿Administras este centro? ';

  @override
  String get accessAskAction => 'Solicita acceso para editar esta página';

  @override
  String get accessManageLead => 'Administras este centro. ';

  @override
  String get accessManageAction => 'Edítalo desde tu panel';

  @override
  String get accessWaitingLead => 'Solicitaste editar esta página. ';

  @override
  String get accessWaitingAction => 'Ver tu solicitud';

  @override
  String get accessTitle => 'Solicitar acceso';

  @override
  String accessIntro(String email) {
    return 'El equipo de Beacon revisará esta información y es posible que se comunique contigo para confirmar tu función en este centro. También puedes escribirnos a $email.';
  }

  @override
  String get accessName => 'Tu nombre';

  @override
  String get accessRole => 'Tu puesto ahí';

  @override
  String get accessContact => 'Teléfono o correo del trabajo';

  @override
  String get accessNote => '¿Algo más? (opcional)';

  @override
  String get accessSend => 'Enviar solicitud';

  @override
  String get accessSent => 'Solicitud enviada. Síguela en tu perfil.';

  @override
  String get accessWaiting =>
      'Ya enviaste una solicitud para este centro. Míralo en tu perfil.';

  @override
  String get accessAlready => 'Ya administras este centro.';

  @override
  String get accessTooMany =>
      'Has enviado varias solicitudes hace poco. Espera antes de enviar otra.';

  @override
  String accessNumber(String number) {
    return 'Número de solicitud: $number';
  }

  @override
  String accessNumberHint(String facility) {
    return 'Lee este número a Beacon ahora, en la llamada a $facility.';
  }

  @override
  String get accessDeclined => 'Acceso no aprobado';

  @override
  String accessWithdrawFrom(String facility) {
    return 'Retirar: $facility';
  }

  @override
  String get accessRequests => 'Solicitudes de acceso';

  @override
  String get accessRequestsNone => 'No hay solicitudes en espera';

  @override
  String get accessRequestsNoneHint =>
      'Aquí aparecen las personas que piden administrar un centro.';

  @override
  String get accessRequestsFailed => 'No se pudieron cargar las solicitudes';

  @override
  String accessWho(String name, String role) {
    return '$name, $role';
  }

  @override
  String accessTheirContact(String contact) {
    return 'Dieron: $contact. Úsalo solo para acordar la llamada.';
  }

  @override
  String accessTheirAccount(String email, String date) {
    return 'Cuenta: $email, creada el $date';
  }

  @override
  String accessManagersAlready(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas ya lo administran',
      one: '1 persona ya lo administra',
      zero: 'Nadie administra este centro todavía',
    );
    return '$_temp0';
  }

  @override
  String accessCallSteps(String name) {
    return '1. Llama a este número y a ningún otro.\n2. Pregunta si $name trabaja ahí y debe editar la página.\n3. Pide a $name que abra Beacon, vaya a Perfil y te lea el número que aparece.';
  }

  @override
  String get accessNoPhone =>
      'La ficha no tiene teléfono. Busca uno en el sitio web oficial del centro antes de llamar.';

  @override
  String accessPhoneEdited(String date) {
    return 'Este número se cambió en Beacon el $date. Compruébalo primero en su sitio web oficial.';
  }

  @override
  String get accessNumberField => 'Número que te leyeron';

  @override
  String get accessWrongNumber => 'Ese no es el número que ven';

  @override
  String get accessGive => 'Dar acceso';

  @override
  String accessGiven(String name, String facility) {
    return '$name ya puede editar $facility.';
  }

  @override
  String get accessDeclineTitle => '¿Rechazar esta solicitud?';

  @override
  String get managersTitle => 'Administradores de centros';

  @override
  String get managersNone => 'Aún no hay administradores';

  @override
  String get managersFailed => 'No se pudieron cargar los administradores';

  @override
  String managersSince(String date) {
    return 'Desde el $date';
  }

  @override
  String managersRemove(String name, String facility) {
    return 'Quitar acceso: $name, $facility';
  }

  @override
  String managersRemoveTitle(String name) {
    return '¿Quitar el acceso de $name?';
  }

  @override
  String managersRemoveBody(String facility) {
    return 'Ya no podrá editar $facility, y se descartarán sus cambios en espera.';
  }

  @override
  String get managersRemoveYes => 'Quitar acceso';

  @override
  String get managersRemoved => 'Acceso retirado.';

  @override
  String accessPending(String facility) {
    return 'Beacon está revisando tu solicitud para $facility';
  }

  @override
  String get accessPendingHint =>
      'Si Beacon llama para confirmar tu función, toca \"Mostrar número\" y léelo.';

  @override
  String get accessShowNumber => 'Mostrar número';

  @override
  String get accessNoNumberYet =>
      'Aún no hay número. Aparece cuando Beacon inicia la llamada.';

  @override
  String get accessBusy =>
      'Varias personas ya solicitaron este centro. Comunícate con Beacon.';

  @override
  String get accessStartCall => 'Iniciar la llamada';

  @override
  String get accessNumberRanOut =>
      'El número venció. Inicia la llamada de nuevo para obtener otro.';

  @override
  String accessPhoneShared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Otras $count fichas tienen este número',
      one: 'Otra ficha tiene este número',
    );
    return '$_temp0';
  }

  @override
  String accessDeclinedBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se rechazaron $count solicitudes anteriores de esta cuenta',
      one: 'Se rechazó 1 solicitud anterior de esta cuenta',
    );
    return '$_temp0';
  }

  @override
  String get accessRequestGone => 'Esta solicitud ya se respondió o se retiró.';
}
