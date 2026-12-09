const { createHash, randomBytes, randomUUID } = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { FieldValue, getFirestore } = require('firebase-admin/firestore');
const { HttpsError, onCall } = require('firebase-functions/v2/https');

initializeApp();

const auth = getAuth();
const db = getFirestore();
const rolesPermitidos = new Set(['cliente', 'empleado']);

function validarDatos(datos) {
  const nombre = typeof datos?.nombre === 'string' ? datos.nombre.trim() : '';
  const correo = typeof datos?.correo === 'string'
    ? datos.correo.trim().toLowerCase()
    : '';
  const rol = datos?.rol;

  if (nombre.length < 2 || nombre.length > 150 ||
      correo.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo) ||
      !rolesPermitidos.has(rol)) {
    throw new HttpsError('invalid-argument', 'Revisa el nombre, correo y rol.');
  }
  return { nombre, correo, rol };
}

async function verificarAdmin(transaccion, uid) {
  const perfil = await transaccion.get(db.collection('usuarios').doc(uid));
  if (perfil.data()?.rol !== 'admin') {
    throw new HttpsError('permission-denied', 'Se requiere una cuenta de administrador.');
  }
}

async function asegurarCuenta(uid, correo, nombre) {
  try {
    await auth.createUser({
      uid,
      email: correo,
      displayName: nombre,
      password: `Aa1!${randomBytes(32).toString('base64url')}`,
    });
  } catch (error) {
    if (error.code !== 'auth/email-already-exists' &&
        error.code !== 'auth/uid-already-exists') {
      throw error;
    }

    // Si otro intento creó esta misma alta, continuamos con el UID reservado.
    const cuenta = await auth.getUser(uid).catch((errorCuenta) => {
      if (errorCuenta.code === 'auth/user-not-found') return null;
      throw errorCuenta;
    });
    if (cuenta?.email?.toLowerCase() !== correo) {
      throw new HttpsError('already-exists', 'Ya hay una cuenta con ese correo.');
    }
  }
}

exports.crearUsuario = onCall({ region: 'us-central1' }, async (request) => {
  const administradorUid = request.auth?.uid;
  if (!administradorUid) {
    throw new HttpsError('unauthenticated', 'Inicia sesión para continuar.');
  }

  const { nombre, correo, rol } = validarDatos(request.data);
  const correoId = createHash('sha256').update(correo).digest('hex');
  const alta = db.collection('altas_usuarios').doc(correoId);

  const reserva = await db.runTransaction(async (transaccion) => {
    await verificarAdmin(transaccion, administradorUid);
    const previa = (await transaccion.get(alta)).data();
    if (previa) {
      if (previa.nombre !== nombre || previa.rol !== rol) {
        throw new HttpsError('already-exists', 'Ya se inició un alta para ese correo.');
      }
      return previa;
    }

    const nueva = { uid: randomUUID(), nombre, rol, completada: false };
    transaccion.create(alta, {
      ...nueva,
      creadoPorUid: administradorUid,
      creadaEn: FieldValue.serverTimestamp(),
    });
    return nueva;
  });

  if (!reserva.completada) {
    await asegurarCuenta(reserva.uid, correo, nombre);
    await db.runTransaction(async (transaccion) => {
      await verificarAdmin(transaccion, administradorUid);
      const actual = (await transaccion.get(alta)).data();
      if (actual.completada) return;

      const perfil = db.collection('usuarios').doc(reserva.uid);
      const previo = (await transaccion.get(perfil)).data();
      transaccion.set(perfil, {
        nombre: previo?.nombre || nombre,
        correo,
        correoContacto: previo?.correoContacto || correo,
        rol,
        creadoEn: previo?.creadoEn ?? FieldValue.serverTimestamp(),
        actualizadoEn: FieldValue.serverTimestamp(),
      });
      transaccion.update(alta, {
        completada: true,
        completadaEn: FieldValue.serverTimestamp(),
      });
    });
  }

  return { uid: reserva.uid };
});
