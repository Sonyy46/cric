import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { before, beforeEach, after, test } from 'node:test';
import {
  initializeTestEnvironment, assertSucceeds, assertFails,
} from '@firebase/rules-unit-testing';
import { collection, doc, getDoc, getDocs, setDoc, updateDoc, deleteDoc, writeBatch } from 'firebase/firestore';

const projectId = 'demo-criclive';
let environment;

before(async () => {
  // This suite must never connect to a real Firebase project.
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error('Run this test inside firebase emulators:exec.');
  }
  environment = await initializeTestEnvironment({
    projectId,
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

beforeEach(async () => environment.clearFirestore());
after(async () => environment?.cleanup());

const key = name => Buffer.from(name.trim().toLowerCase()).toString('base64url');
const teamRef = (db, uid, id) => doc(db, 'users', uid, 'teams', id);
const nameRef = (db, uid, name) => doc(db, 'users', uid, 'teamNames', key(name));
const teamData = (id, name) => ({ id, name, shortName: 'KGK', players: [], nameKey: key(name) });

function createTeam(db, uid, id, name) {
  const batch = writeBatch(db);
  batch.set(teamRef(db, uid, id), teamData(id, name));
  batch.set(nameRef(db, uid, name), { teamId: id });
  return batch.commit();
}

test('only the owner can list, read or mutate teams; unauthenticated access is denied', async () => {
  const owner = environment.authenticatedContext('alice').firestore();
  const other = environment.authenticatedContext('bob').firestore();
  const guest = environment.unauthenticatedContext().firestore();
  await assertSucceeds(createTeam(owner, 'alice', 't1', 'Kangra Kings'));
  const snapshot = await assertSucceeds(getDocs(collection(owner, 'users/alice/teams')));
  assert.equal(snapshot.size, 1);
  await assertFails(getDoc(teamRef(other, 'alice', 't1')));
  await assertFails(getDocs(collection(guest, 'users/alice/teams')));
  await assertFails(updateDoc(teamRef(other, 'alice', 't1'), { shortName: 'BAD' }));
  await assertFails(getDoc(nameRef(other, 'alice', 'Kangra Kings')));
  await assertFails(createTeam(other, 'alice', 't2', 'Delhi'));
  await assertFails(createTeam(guest, 'guest', 't1', 'Delhi'));
  await assertSucceeds(createTeam(other, 'bob', 't1', 'Kangra Kings'));
});

test('team and reservation must be consistent; duplicate reservation and standalone delete are denied', async () => {
  const db = environment.authenticatedContext('alice').firestore();
  await assertFails(setDoc(teamRef(db, 'alice', 't1'), teamData('t1', 'Kangra Kings')));
  await assertFails(setDoc(nameRef(db, 'alice', 'Kangra Kings'), { teamId: 't1' }));
  await assertSucceeds(createTeam(db, 'alice', 't1', 'Kangra Kings'));
  await assertFails(createTeam(db, 'alice', 't2', 'Kangra Kings'));
  await assertFails(deleteDoc(teamRef(db, 'alice', 't1')));
  await assertFails(deleteDoc(nameRef(db, 'alice', 'Kangra Kings')));
  await assertFails(updateDoc(teamRef(db, 'alice', 't1'), { players: Array(101).fill({ id: 'p' }) }));
  await assertSucceeds(updateDoc(teamRef(db, 'alice', 't1'), { players: [{ id: 'p1', name: 'Aman', role: 'batter', jersey: null, battingStyle: 'unspecified', bowlingStyle: 'unspecified', isCaptain: false }] }));
});

test('atomic rename and delete release the name for reuse', async () => {
  const db = environment.authenticatedContext('alice').firestore();
  await assertSucceeds(createTeam(db, 'alice', 't1', 'Kangra Kings'));
  const rename = writeBatch(db);
  rename.delete(nameRef(db, 'alice', 'Kangra Kings'));
  rename.set(nameRef(db, 'alice', 'Kangra Royals'), { teamId: 't1' });
  rename.set(teamRef(db, 'alice', 't1'), teamData('t1', 'Kangra Royals'));
  await assertSucceeds(rename.commit());
  await assertSucceeds(createTeam(db, 'alice', 't2', 'Kangra Kings'));
  const remove = writeBatch(db);
  remove.delete(nameRef(db, 'alice', 'Kangra Royals'));
  remove.delete(teamRef(db, 'alice', 't1'));
  await assertSucceeds(remove.commit());
  await assertSucceeds(createTeam(db, 'alice', 't3', 'Kangra Royals'));
  await assertFails(setDoc(doc(db, 'matches', 'not-public-yet'), { score: 10 }));
});
