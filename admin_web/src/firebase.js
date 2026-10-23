import { initializeApp } from 'firebase/app';
import { getFirestore } from 'firebase/firestore';

const firebaseConfig = {
  apiKey: 'PASTE_YOURS_HERE',
  authDomain: 'patient-speech-research.firebaseapp.com',
  projectId: 'patient-speech-research',
  storageBucket: 'patient-speech-research.firebasestorage.app',
  messagingSenderId: 'PASTE_YOURS_HERE',
  appId: 'PASTE_YOURS_HERE',
};

const app = initializeApp(firebaseConfig);

export const db = getFirestore(app);