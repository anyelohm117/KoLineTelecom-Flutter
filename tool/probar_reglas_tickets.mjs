import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, updateDoc, where } from 'firebase/firestore';

const host = process.env.FIRESTORE_EMULATOR_HOST ?? '';
if (!/^(127\.0\.0\.1|localhost):[0-9]+$/.test(host)) {
  throw new Error('Ejecuta esta prueba con el emulador local de Firestore.');
}

const env = await initializeTestEnvironment({
  projectId: 'demo-koline-backend-tickets',
  firestore: { rules: readFileSync('firestore.rules', 'utf8') },
});

try {
  const roles = {
    admin: 'admin',
    tecnico: 'tecnico',
    otro: 'tecnico',
    cliente: 'cliente',
    segundoCliente: 'cliente',
    empleado: 'empleado',
  };
  const clienteUid = 'cliente';
  const servicioId = 'servicio';
  const paqueteId = 'plan';

  const ticket = (db, id) => doc(db, 'usuarios', clienteUid, 'tickets', id);
  await env.withSecurityRulesDisabled(async (contexto) => {
    const db = contexto.firestore();
    for (const [uid, rol] of Object.entries(roles)) {
      await setDoc(doc(db, 'usuarios', uid), { rol });
    }
    await setDoc(ticket(db, 'anterior'), {
      folio: 'TK-anterior',
      cliente: 'Cliente',
      asunto: 'Ticket anterior',
      descripcion: 'Creado antes de vincular servicios',
      categoria: 'otro',
      estado: 'resuelto',
      fechaCreacion: new Date('2026-11-01T00:00:00Z'),
    });
    await setDoc(doc(db, 'usuarios', 'segundoCliente', 'tickets', 'otro-reporte'), {
      estado: 'enProceso',
    });
    await setDoc(doc(db, 'servicios', servicioId), {
      clienteUid,
      clienteNombre: 'Cliente',
      estado: 'activo',
      paqueteId,
      paqueteNombre: 'Plan',
      tecnicosAsignados: ['tecnico'],
    });
  });

  const [admin, tecnico, otro, cliente, empleado] = [
    'admin', 'tecnico', 'otro', 'cliente', 'empleado',
  ].map((uid) => env.authenticatedContext(uid).firestore());
  const sinSesion = env.unauthenticatedContext().firestore();
  const actual = ticket(admin, 'uno');
  const cambio = {
    asunto: 'Asunto corregido',
    descripcion: 'Aclaración',
    categoria: 'otro',
  };

  await assertSucceeds(setDoc(ticket(tecnico, 'uno'), {
    folio: 'TK-uno',
    cliente: 'Cliente',
    asunto: 'Reporte original',
    descripcion: 'Descripción inicial',
    categoria: 'sinServicio',
    estado: 'abierto',
    fechaCreacion: serverTimestamp(),
    clienteUid,
    servicioId,
    paqueteId,
    paqueteNombre: 'Plan',
    creadoPorUid: 'tecnico',
    creadoPorRol: 'tecnico',
  }));

  const consultarClientes = (db) => query(
    collection(db, 'usuarios'), where('rol', '==', 'cliente'),
  );
  const perfiles = await assertSucceeds(getDocs(consultarClientes(admin)));
  assert.deepEqual(perfiles.docs.map((doc) => doc.id).sort(), [
    'cliente', 'segundoCliente',
  ]);
  await assertFails(getDocs(consultarClientes(cliente)));
  await assertFails(getDocs(collection(cliente, 'usuarios', 'segundoCliente', 'tickets')));

  async function estadosDelPanel() {
    const resultados = await Promise.all(perfiles.docs.map(
      ({ ref }) => assertSucceeds(getDocs(collection(ref, 'tickets'))),
    ));
    return resultados.flatMap(({ docs }) => docs.map((doc) => doc.data().estado)).sort();
  }

  assert.deepEqual(await estadosDelPanel(), ['abierto', 'enProceso', 'resuelto']);

  for (const cuenta of [tecnico, otro, cliente, empleado, sinSesion]) {
    await assertFails(updateDoc(ticket(cuenta, 'uno'), cambio));
    await assertFails(deleteDoc(ticket(cuenta, 'uno')));
  }

  for (const invalido of [
    { clienteUid: 'otro' },
    { fechaCreacion: serverTimestamp() },
    { paqueteId: 'otro' },
    { categoria: 'desconocida' },
    { asunto: '' },
    { descripcion: 'x'.repeat(2001) },
  ]) {
    await assertFails(updateDoc(actual, { ...cambio, ...invalido }));
  }

  await assertSucceeds(updateDoc(ticket(tecnico, 'uno'), { estado: 'enProceso' }));
  assert.deepEqual(await estadosDelPanel(), ['enProceso', 'enProceso', 'resuelto']);
  await assertSucceeds(updateDoc(actual, cambio));
  const guardado = (await assertSucceeds(getDoc(ticket(cliente, 'uno')))).data();
  assert.equal(guardado.asunto, cambio.asunto);
  assert.equal(guardado.estado, 'enProceso');
  assert.equal(guardado.creadoPorUid, 'tecnico');
  assert.equal(guardado.paqueteId, paqueteId);

  await assertSucceeds(updateDoc(ticket(admin, 'anterior'), cambio));
  const anterior = (await assertSucceeds(getDoc(ticket(cliente, 'anterior')))).data();
  assert.equal(anterior.asunto, cambio.asunto);
  assert.equal(anterior.estado, 'resuelto');
  assert.equal(Object.hasOwn(anterior, 'servicioId'), false);

  await assertSucceeds(deleteDoc(actual));
  await assertSucceeds(deleteDoc(actual));
  assert.equal((await assertSucceeds(getDoc(actual))).exists(), false);
  assert.deepEqual(await estadosDelPanel(), ['enProceso', 'resuelto']);
  console.log('Alta, cambios, eliminación y lecturas del panel por rol verificados.');
} finally {
  await env.cleanup();
}
