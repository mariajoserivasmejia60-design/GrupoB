const { isDeepStrictEqual } = require('node:util');
const { applicationDefault, initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

async function migrar() {
  const [projectId, modo, ...extras] = process.argv.slice(2);
  if (!projectId || (modo && modo !== '--aplicar') || extras.length) {
    throw new Error('Uso: node scripts/migrar_autores.cjs <proyecto> [--aplicar]');
  }

  const db = getFirestore(initializeApp({
    projectId,
    credential: applicationDefault(),
  }));
  const destino = db.collection('autores');
  const [origen, actuales, libros] = await Promise.all([
    db.collection('autores ').get(),
    destino.get(),
    db.collection('libros').get(),
  ]);
  const porId = new Map(actuales.docs.map((doc) => [doc.id, doc.data()]));
  const faltantes = origen.docs.filter((doc) => !porId.has(doc.id));
  const conflictos = origen.docs.filter(
    (doc) => porId.has(doc.id) && !isDeepStrictEqual(porId.get(doc.id), doc.data()),
  );
  const idsFinales = new Set([...porId.keys(), ...origen.docs.map((doc) => doc.id)]);
  const sinAutor = libros.docs.filter((doc) => !idsFinales.has(doc.get('autorId')));

  console.log(`Proyecto: ${projectId}. Autores por copiar: ${faltantes.length}.`);
  if (conflictos.length) {
    throw new Error(`IDs con datos distintos en ambas colecciones: ${conflictos.map((doc) => doc.id).join(', ')}. Revisa los conflictos antes de migrar.`);
  }
  if (sinAutor.length) {
    throw new Error(`Libros sin autor válido: ${sinAutor.map((doc) => doc.id).join(', ')}. Corrige sus referencias antes de migrar.`);
  }
  if (modo !== '--aplicar') {
    console.log('Vista previa. Agrega --aplicar para copiar los documentos.');
    return;
  }

  for (const doc of faltantes) {
    await destino.doc(doc.id).create(doc.data());
  }
  console.log(`Autores copiados con sus IDs originales: ${faltantes.length}.`);
}

migrar().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
