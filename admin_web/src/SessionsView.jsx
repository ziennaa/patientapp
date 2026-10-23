import { useEffect, useMemo, useState } from 'react';

import {
  collection,
  doc,
  onSnapshot,
  orderBy,
  query,
  serverTimestamp,
  updateDoc,
} from 'firebase/firestore';

import {
  CheckCircle2,
  Play,
  Save,
  TriangleAlert,
  XCircle,
} from 'lucide-react';

import { db } from './firebase';


function formatDate(timestamp) {
  if (!timestamp?.toDate) {
    return '—';
  }

  return timestamp.toDate().toLocaleString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  });
}


function SessionsView({ searchTerm = '' }) {
  const [sessions, setSessions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState('');

  const [selectedId, setSelectedId] = useState(null);

  const [audioError, setAudioError] = useState('');

  const [reviewSelections, setReviewSelections] =
    useState({});

  const [savingReview, setSavingReview] =
    useState(false);

  const [reviewMessage, setReviewMessage] =
    useState('');


  useEffect(() => {
    const sessionsQuery = query(
      collection(db, 'sessions'),
      orderBy('createdAt', 'desc')
    );

    const unsubscribe = onSnapshot(
      sessionsQuery,

      (snapshot) => {
        const rows = snapshot.docs.map(
          (document) => ({
            id: document.id,
            ...document.data(),
          })
        );

        setSessions(rows);
        setLoading(false);
        setLoadError('');
      },

      (error) => {
        console.error(
          'Sessions Firestore error:',
          error
        );

        setLoadError(error.message);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);


  const visibleSessions = useMemo(() => {
    const needle =
      searchTerm.trim().toLowerCase();

    if (!needle) {
      return sessions;
    }

    return sessions.filter((session) => {
      const trialValues =
        Array.isArray(session.trials)
          ? session.trials.flatMap(
              (trial) => [
                trial.targetWord,
                trial.transcript,
              ]
            )
          : [];

      return [
        session.studyId,
        session.language,
        session.score,
        session.status,
        ...trialValues,
      ]
        .filter(
          (value) =>
            value !== undefined &&
            value !== null
        )
        .some((value) =>
          value
            .toString()
            .toLowerCase()
            .includes(needle)
        );
    });
  }, [sessions, searchTerm]);


  const selectedSession = useMemo(
    () =>
      sessions.find(
        (session) =>
          session.id === selectedId
      ) || null,
    [sessions, selectedId]
  );


  useEffect(() => {
    if (visibleSessions.length === 0) {
      setSelectedId(null);
      return;
    }

    const selectedStillVisible =
      visibleSessions.some(
        (session) =>
          session.id === selectedId
      );

    if (!selectedStillVisible) {
      setSelectedId(
        visibleSessions[0].id
      );
    }
  }, [
    visibleSessions,
    selectedId,
  ]);


  const selectedTrials =
    Array.isArray(selectedSession?.trials)
      ? selectedSession.trials
      : [];


  useEffect(() => {
    if (!selectedSession) {
      setReviewSelections({});
      return;
    }

    const existingReviews = {};

    selectedTrials.forEach(
      (trial, index) => {
        existingReviews[index] =
          trial.researcherResult || '';
      }
    );

    setReviewSelections(existingReviews);
    setReviewMessage('');
  }, [selectedSession?.id]);


  function playRecording(audioUrl) {
    if (!audioUrl) {
      setAudioError(
        'Audio is not available for this trial.'
      );

      return;
    }

    setAudioError('');

    const audio = new Audio(audioUrl);

    audio.play().catch((error) => {
      console.error(error);

      setAudioError(
        'Could not play this recording. Make sure the FastAPI backend is running.'
      );
    });
  }


  function setTrialReview(index, value) {
    setReviewSelections(
      (previous) => ({
        ...previous,
        [index]: value,
      })
    );

    setReviewMessage('');
  }


  const reviewedCount =
    selectedTrials.filter(
      (_, index) =>
        Boolean(reviewSelections[index])
    ).length;


  const reviewedScore =
    selectedTrials.reduce(
      (score, _, index) => {
        const result =
          reviewSelections[index];

        if (
          result === 'correct' ||
          result === 'asr_error'
        ) {
          return score + 1;
        }

        return score;
      },
      0
    );


  async function saveResearcherReview() {
    if (!selectedSession) {
      return;
    }

    if (reviewedCount === 0) {
      setReviewMessage(
        'Review at least one word before saving.'
      );

      return;
    }

    try {
      setSavingReview(true);
      setReviewMessage('');

      const updatedTrials =
        selectedTrials.map(
          (trial, index) => {
            const result =
              reviewSelections[index];

            if (!result) {
              return trial;
            }

            return {
              ...trial,

              researcherResult:
                result,

              researcherCorrect:
                result === 'correct' ||
                result === 'asr_error',
            };
          }
        );

      await updateDoc(
        doc(
          db,
          'sessions',
          selectedSession.id
        ),
        {
          trials: updatedTrials,

          reviewedScore:
            reviewedScore,

          reviewedTrials:
            reviewedCount,

          reviewStatus:
            reviewedCount ===
            selectedTrials.length
              ? 'reviewed'
              : 'partially_reviewed',

          reviewedAt:
            serverTimestamp(),
        }
      );

      setReviewMessage(
        'Researcher review saved.'
      );
    } catch (error) {
      console.error(error);

      setReviewMessage(
        'Could not save researcher review.'
      );
    } finally {
      setSavingReview(false);
    }
  }


  return (
    <>
      {loadError && (
        <div className="systemError">
          Could not load sessions:{' '}
          {loadError}
        </div>
      )}

      <section className="contentSplit">
        <div className="tablePanel">
          {loading ? (
            <div className="emptyState">
              Loading word sessions...
            </div>
          ) : visibleSessions.length ===
            0 ? (
            <div className="emptyState">
              No word sessions found.
            </div>
          ) : (
            <>
              <div className="tableScroll">
                <table>
                  <thead>
                    <tr>
                      <th>Study ID</th>
                      <th>Language</th>
                      <th>Automatic</th>
                      <th>Reviewed</th>
                      <th>Words</th>
                      <th>Status</th>
                      <th>Date</th>
                    </tr>
                  </thead>

                  <tbody>
                    {visibleSessions.map(
                      (session) => {
                        const selected =
                          selectedSession?.id ===
                          session.id;

                        return (
                          <tr
                            key={session.id}
                            className={
                              selected
                                ? 'selectedRow'
                                : ''
                            }
                            onClick={() =>
                              setSelectedId(
                                session.id
                              )
                            }
                          >
                            <td className="studyLink">
                              {session.studyId ||
                                '—'}
                            </td>

                            <td>
                              {session.language ||
                                '—'}
                            </td>

                            <td>
                              <span className="sessionScoreChip">
                                {session.score ??
                                  0}
                                {' / '}
                                {session.totalWords ??
                                  5}
                              </span>
                            </td>

                            <td>
                              {session.reviewedTrials ===
                              session.totalWords ? (
                                <span className="reviewedScoreChip">
                                  {session.reviewedScore ??
                                    0}
                                  {' / '}
                                  {session.totalWords ??
                                    5}
                                </span>
                              ) : (
                                <span className="notReviewedText">
                                  Not fully reviewed
                                </span>
                              )}
                            </td>

                            <td>
                              {session.totalWords ??
                                5}
                            </td>

                            <td>
                              <span className="statusChip reviewed">
                                {session.status ||
                                  'completed'}
                              </span>
                            </td>

                            <td className="dateCell">
                              {formatDate(
                                session.createdAt
                              )}
                            </td>
                          </tr>
                        );
                      }
                    )}
                  </tbody>
                </table>
              </div>

              <div className="tableFooter">
                Showing{' '}
                {visibleSessions.length}{' '}
                {visibleSessions.length ===
                1
                  ? 'session'
                  : 'sessions'}
              </div>
            </>
          )}
        </div>


        <aside className="detailsPanel sessionDetailsPanel">
          {!selectedSession ? (
            <div className="detailsEmpty">
              Select a word session to view
              its results.
            </div>
          ) : (
            <>
              <div className="detailsHeader">
                <div>
                  <p className="sectionEyebrow">
                    Word Session
                  </p>

                  <h2>
                    {selectedSession.studyId ||
                      'Untitled session'}
                  </h2>
                </div>
              </div>


              <div className="detailSummary">
                <div>
                  <span>Language</span>

                  <strong>
                    {selectedSession.language ||
                      '—'}
                  </strong>
                </div>

                <div>
                  <span>Automatic Score</span>

                  <strong className="sessionScoreLarge">
                    {selectedSession.score ??
                      0}
                    {' / '}
                    {selectedSession.totalWords ??
                      5}
                  </strong>
                </div>

                <div>
                  <span>
                    Researcher Score
                  </span>

                  <strong className="reviewedScoreLarge">
                    {reviewedScore}
                    {' / '}
                    {selectedSession.totalWords ??
                      5}
                  </strong>

                  <small className="reviewProgress">
                    {reviewedCount}
                    {' / '}
                    {selectedSession.totalWords ??
                      5}
                    {' reviewed'}
                  </small>
                </div>

                <div>
                  <span>Completed</span>

                  <strong>
                    {formatDate(
                      selectedSession.createdAt
                    )}
                  </strong>
                </div>
              </div>


              <div className="sessionScoreNotice">
                Automatic score uses exact
                normalized comparison between
                the target word and Whisper
                transcript. Researcher review
                can correct ASR mistakes after
                listening to the recording.
              </div>


              {audioError && (
                <div className="sessionAudioError">
                  {audioError}
                </div>
              )}


              <div className="sessionTrials">
                <div className="sessionTrialsHeader">
                  Word Results
                </div>

                {selectedTrials.map(
                  (trial, index) => {
                    const review =
                      reviewSelections[index];

                    return (
                      <div
                        className={`sessionTrial ${
                          trial.correct === true
                            ? 'correct'
                            : 'incorrect'
                        }`}
                        key={
                          trial.recordingId ||
                          index
                        }
                      >
                        <div className="sessionTrialTop">
                          <div className="trialNumber">
                            {index + 1}
                          </div>

                          <div className="trialText">
                            <strong>
                              {trial.targetWord ||
                                '—'}
                            </strong>

                            <span>
                              Transcript:{' '}
                              {trial.transcript ||
                                '—'}
                            </span>
                          </div>

                          <div className="trialResult">
                            {trial.correct ===
                            true ? (
                              <>
                                <CheckCircle2
                                  size={18}
                                />

                                <span>
                                  Automatic:
                                  Correct
                                </span>
                              </>
                            ) : (
                              <>
                                <XCircle
                                  size={18}
                                />

                                <span>
                                  Automatic:
                                  Incorrect
                                </span>
                              </>
                            )}
                          </div>
                        </div>


                        <div className="sessionTrialMeta">
                          <span>
                            Duration:{' '}
                            {trial.durationSeconds ??
                              0}
                            s
                          </span>

                          <span>
                            Replays:{' '}
                            {trial.replayCount ??
                              0}
                          </span>

                          <button
                            type="button"
                            className="sessionPlayButton"
                            disabled={
                              !trial.audioUrl
                            }
                            onClick={() =>
                              playRecording(
                                trial.audioUrl
                              )
                            }
                          >
                            <Play size={13} />

                            Play response
                          </button>
                        </div>


                        <div className="researcherTrialReview">
                          <span className="reviewLabel">
                            Researcher review
                          </span>

                          <div className="reviewChoiceRow">
                            <button
                              type="button"
                              className={
                                review ===
                                'correct'
                                  ? 'reviewChoice correct active'
                                  : 'reviewChoice correct'
                              }
                              onClick={() =>
                                setTrialReview(
                                  index,
                                  'correct'
                                )
                              }
                            >
                              <CheckCircle2
                                size={14}
                              />

                              Correct response
                            </button>

                            <button
                              type="button"
                              className={
                                review ===
                                'incorrect'
                                  ? 'reviewChoice incorrect active'
                                  : 'reviewChoice incorrect'
                              }
                              onClick={() =>
                                setTrialReview(
                                  index,
                                  'incorrect'
                                )
                              }
                            >
                              <XCircle
                                size={14}
                              />

                              Incorrect response
                            </button>

                            <button
                              type="button"
                              className={
                                review ===
                                'asr_error'
                                  ? 'reviewChoice asr active'
                                  : 'reviewChoice asr'
                              }
                              onClick={() =>
                                setTrialReview(
                                  index,
                                  'asr_error'
                                )
                              }
                            >
                              <TriangleAlert
                                size={14}
                              />

                              ASR error
                            </button>
                          </div>

                          {review ===
                            'asr_error' && (
                            <div className="asrExplanation">
                              Audio response is
                              correct, but Whisper
                              transcription is
                              wrong. Counts as
                              correct in the
                              researcher score.
                            </div>
                          )}
                        </div>
                      </div>
                    );
                  }
                )}


                <div className="reviewSaveArea">
                  <div>
                    <strong>
                      Researcher score:{' '}
                      {reviewedScore} /{' '}
                      {selectedSession.totalWords ??
                        5}
                    </strong>

                    <span>
                      {reviewedCount} of{' '}
                      {selectedSession.totalWords ??
                        5}{' '}
                      words reviewed
                    </span>
                  </div>

                  <button
                    type="button"
                    className="saveResearchReviewButton"
                    onClick={
                      saveResearcherReview
                    }
                    disabled={savingReview}
                  >
                    <Save size={15} />

                    {savingReview
                      ? 'Saving...'
                      : 'Save Researcher Review'}
                  </button>
                </div>


                {reviewMessage && (
                  <div className="reviewMessage">
                    {reviewMessage}
                  </div>
                )}
              </div>


              <div className="sessionMetadata">
                <div>
                  <span>
                    Transcription Engine
                  </span>

                  <strong>
                    {selectedSession.transcriptionEngine ||
                      '—'}
                  </strong>
                </div>

                <div>
                  <span>Whisper Model</span>

                  <strong>
                    {selectedSession.whisperModel ||
                      '—'}
                  </strong>
                </div>

                <div>
                  <span>Scoring Method</span>

                  <code>
                    {selectedSession.scoringMethod ||
                      '—'}
                  </code>
                </div>

                <div>
                  <span>
                    Firestore document
                  </span>

                  <code>
                    {selectedSession.id}
                  </code>
                </div>
              </div>
            </>
          )}
        </aside>
      </section>
    </>
  );
}


export default SessionsView;