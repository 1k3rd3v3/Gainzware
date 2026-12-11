# Reglas extra para R8 (el reductor de código de la versión release). ADR 0010.

# ML Kit trae WorkManager 2.7.0, que usa Room 2.2.5. Room crea su base con
# reflexión (busca la clase "<Nombre>_Impl" y llama a su constructor vacío),
# pero las reglas de Room 2.2.5 solo conservan la clase, no el constructor.
# El R8 actual (modo completo) lo elimina y la app se cierra al arrancar con
# "Failed to create an instance of androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}

# ML Kit arranca la detección de pose y el escáner de códigos creando sus
# "registrars" por reflexión (MlKitInitProvider → ComponentDiscovery). Sin el
# constructor vacío, la visión y el escáner fallan con "Could not instantiate
# com.google.mlkit.vision.pose.internal.PoseRegistrar".
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}
