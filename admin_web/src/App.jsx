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
  Check,
  ClipboardCheck,
  Flag,
  Play,
  Search,
} from 'lucide-react';

import { db } from './firebase';
import SessionsView from './SessionsView';
import './App.css';

function formatDate(timestamp) {
  if (!timestamp?.toDate) return '—';

  return timestamp.toDate().toLocaleString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  });
}

function formatDuration(seconds = 0) {
  const value = Number(seconds) || 0;
  const minutes = Math.floor(value / 60);
  const remaining = value % 60;

  return `${minutes}:${remaining.toString().padStart(2, '0')}`;
}

function queueKey(submission) {
  if (submission.flagged === true) {
    return 'flagged';
  }

  const status = (submission.status || '').toLowerCase();

  if (status === 'reviewed') {
    return 'reviewed';
  }

  return 'needs-review';
}

function queueLabel(submission) {
  const key = queueKey(submission);

  if (key === 'reviewed') {
    return 'Reviewed';
  }

  if (key === 'flagged') {
    return 'Flagged';
  }

  return 'Needs Review';
}

function App() {
  const [submissions, setSubmissions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState('');

  const [activeQueue, setActiveQueue] =
    useState('needs-review');

  const [searchTerm, setSearchTerm] = useState('');

  const [selectedId, setSelectedId] =
    useState(null);

  const [panelTab, setPanelTab] =
    useState('audio');

  const [
    correctedTranscript,
    setCorrectedTranscript,
  ] = useState('');

  const [reviewResult, setReviewResult] =
    useState('');

  const [notes, setNotes] = useState('');

  const [saving, setSaving] = useState(false);
  const [workspace, setWorkspace] =
  useState('submissions');

  const [formError, setFormError] =
    useState('');

  const [toast, setToast] = useState('');

  useEffect(() => {
    const submissionsQuery = query(
      collection(db, 'submissions'),
      orderBy('createdAt', 'desc')
    );

    const unsubscribe = onSnapshot(
      submissionsQuery,
      (snapshot) => {
        const rows = snapshot.docs.map(
          (document) => ({
            id: document.id,
            ...document.data(),
          })
        );

        setSubmissions(rows);
        setLoading(false);
        setLoadError('');
      },
      (error) => {
        console.error(
          'Firestore error:',
          error
        );

        setLoadError(error.message);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, []);

  const counts = useMemo(() => {
    const result = {
      'needs-review': 0,
      reviewed: 0,
      flagged: 0,
    };

    submissions.forEach((submission) => {
      result[queueKey(submission)] += 1;
    });

    return result;
  }, [submissions]);

  const visibleSubmissions = useMemo(() => {
    const needle =
      searchTerm.trim().toLowerCase();

    return submissions.filter(
      (submission) => {
        if (
          queueKey(submission) !== activeQueue
        ) {
          return false;
        }

        if (!needle) {
          return true;
        }

        return [
          submission.studyId,
          submission.language,
          submission.transcript,
          submission.correctedTranscript,
          submission.recordingId,
        ]
          .filter(Boolean)
          .some((value) =>
            value
              .toString()
              .toLowerCase()
              .includes(needle)
          );
      }
    );
  }, [
    submissions,
    activeQueue,
    searchTerm,
  ]);

  const selectedSubmission = useMemo(
    () =>
      submissions.find(
        (submission) =>
          submission.id === selectedId
      ) || null,
    [submissions, selectedId]
  );

  useEffect(() => {
    if (visibleSubmissions.length === 0) {
      setSelectedId(null);
      return;
    }

    const currentIsVisible =
      visibleSubmissions.some(
        (submission) =>
          submission.id === selectedId
      );

    if (!currentIsVisible) {
      setSelectedId(
        visibleSubmissions[0].id
      );

      setPanelTab('audio');
    }
  }, [
    visibleSubmissions,
    selectedId,
  ]);

  useEffect(() => {
    if (!selectedSubmission) {
      setCorrectedTranscript('');
      setReviewResult('');
      setNotes('');
      setFormError('');
      return;
    }

    setCorrectedTranscript(
      selectedSubmission.correctedTranscript ||
        selectedSubmission.transcript ||
        ''
    );

    setReviewResult(
      selectedSubmission.reviewResult || ''
    );

    setNotes(
      selectedSubmission.notes || ''
    );

    setFormError('');
  }, [selectedSubmission]);

  function showToast(message) {
    setToast(message);

    window.setTimeout(() => {
      setToast('');
    }, 2200);
  }

  function openSubmission(
    submission,
    tab = 'audio'
  ) {
    setSelectedId(submission.id);
    setPanelTab(tab);
  }

  function playRecording(submission) {
    if (!submission?.audioUrl) {
      showToast(
        'Audio is not available for this submission.'
      );

      return;
    }

    const audio = new Audio(
      submission.audioUrl
    );

    audio.play().catch((error) => {
      console.error(error);

      showToast(
        'Could not play the recording.'
      );
    });
  }

  async function saveReview() {
    if (!selectedSubmission) {
      return;
    }

    if (!reviewResult) {
      setFormError(
        'Select a transcription quality before saving.'
      );

      return;
    }

    try {
      setSaving(true);
      setFormError('');

      await updateDoc(
        doc(
          db,
          'submissions',
          selectedSubmission.id
        ),
        {
          correctedTranscript,
          reviewResult,
          notes,
          status: 'reviewed',
          reviewedAt:
            serverTimestamp(),
        }
      );

      showToast(
        'Review saved successfully.'
      );
    } catch (error) {
      console.error(error);

      setFormError(
        'Could not save the review. Please try again.'
      );
    } finally {
      setSaving(false);
    }
  }

  async function toggleFlag() {
    if (!selectedSubmission) {
      return;
    }

    try {
      await updateDoc(
        doc(
          db,
          'submissions',
          selectedSubmission.id
        ),
        {
          flagged:
            !selectedSubmission.flagged,

          flaggedAt:
            !selectedSubmission.flagged
              ? serverTimestamp()
              : null,
        }
      );

      showToast(
        selectedSubmission.flagged
          ? 'Flag removed.'
          : 'Submission flagged.'
      );
    } catch (error) {
      console.error(error);

      showToast(
        'Could not update flag.'
      );
    }
  }

  const queueTabs = [
    [
      'needs-review',
      'Needs Review',
    ],
    [
      'reviewed',
      'Reviewed',
    ],
    [
      'flagged',
      'Flagged',
    ],
  ];
  if (workspace === 'sessions') {
    return (
      <div className="appShell">
        <header className="topBar">
          <div className="productIdentity">
            <div className="brandMark">
              SR
            </div>

            <div>
              <div className="productName">
                Speech Research
              </div>

              <div className="productSub">
                Review Console
              </div>
            </div>
          </div>


          <div className="topBarRight">
            <div className="globalSearch">
              <Search size={17} />

              <input
                value={searchTerm}
                onChange={(event) =>
                  setSearchTerm(
                    event.target.value
                  )
                }
                placeholder="Search sessions, words, or transcripts..."
              />
            </div>


            <div className="userBlock">
              <div className="userAvatar">
                R
              </div>

              <div>
                <div className="userName">
                  Researcher
                </div>

                <div className="userRole">
                  Reviewer
                </div>
              </div>
            </div>
          </div>
        </header>


        <main className="mainArea">
          <div className="workspaceSwitch">
            <button
              type="button"
              className="workspaceButton"
              onClick={() =>
                setWorkspace('submissions')
              }
            >
              Speech Submissions
            </button>

            <button
              type="button"
              className="workspaceButton active"
            >
              Word Sessions
            </button>
          </div>


          <section className="pageIntro">
            <h1>Word Sessions</h1>

            <p>
              Review five-word listening
              and repetition sessions,
              transcripts, audio responses,
              and automatic scores.
            </p>
          </section>


          <SessionsView
            searchTerm={searchTerm}
          />
        </main>
      </div>
    );
  }

  return (
    <div className="appShell">
      <header className="topBar">
        <div className="productIdentity">
          <div className="brandMark">
            SR
          </div>

          <div>
            <div className="productName">
              Speech Research
            </div>

            <div className="productSub">
              Review Console
            </div>
          </div>
        </div>

        <div className="topBarRight">
          <div className="globalSearch">
            <Search size={17} />

            <input
              value={searchTerm}
              onChange={(event) =>
                setSearchTerm(
                  event.target.value
                )
              }
              placeholder={
                workspace === 'sessions'
                  ? 'Search sessions, words, or transcripts...'
                  : 'Search study IDs, language, or transcript...'
              }
            />
          </div>

          <div className="userBlock">
            <div className="userAvatar">
              R
            </div>

            <div>
              <div className="userName">
                Researcher
              </div>

              <div className="userRole">
                Reviewer
              </div>
            </div>
          </div>
        </div>
      </header>

      <main className="mainArea">
      <div className="workspaceSwitch">
  <button
    type="button"
    className="workspaceButton active"
  >
    Speech Submissions
  </button>

  <button
    type="button"
    className="workspaceButton"
    onClick={() =>
      setWorkspace('sessions')
    }
  >
    Word Sessions
  </button>
</div>


<section className="pageIntro">
  <h1>
    Submission Review Queue
  </h1>

  <p>
    Review and annotate speech
    recordings for research
    analysis.
  </p>
</section>

        <section className="queueControls">
          <div className="queueTabs">
            {queueTabs.map(
              ([key, label]) => (
                <button
                  key={key}
                  type="button"
                  className={
                    activeQueue === key
                      ? 'queueTab active'
                      : 'queueTab'
                  }
                  onClick={() =>
                    setActiveQueue(key)
                  }
                >
                  <span>
                    {label}
                  </span>

                  <span className="queueCount">
                    {counts[key]}
                  </span>
                </button>
              )
            )}
          </div>
        </section>

        {loadError && (
          <div className="systemError">
            Could not load submissions:{' '}
            {loadError}
          </div>
        )}

        <section className="contentSplit">
          <div className="tablePanel">
            {loading ? (
              <div className="emptyState">
                Loading submissions...
              </div>
            ) : visibleSubmissions.length ===
              0 ? (
              <div className="emptyState">
                No submissions in this
                queue.
              </div>
            ) : (
              <>
                <div className="tableScroll">
                  <table>
                    <thead>
                      <tr>
                        <th>Study ID</th>
                        <th>Language</th>
                        <th>Duration</th>
                        <th>
                          Transcript Summary
                        </th>
                        <th>Audio</th>
                        <th>
                          Reviewer Status
                        </th>
                        <th>
                          Last Updated
                        </th>
                        <th className="actionsCol">
                          Actions
                        </th>
                      </tr>
                    </thead>

                    <tbody>
                      {visibleSubmissions.map(
                        (submission) => {
                          const selected =
                            selectedSubmission?.id ===
                            submission.id;

                          return (
                            <tr
                              key={
                                submission.id
                              }
                              className={
                                selected
                                  ? 'selectedRow'
                                  : ''
                              }
                              onClick={() =>
                                openSubmission(
                                  submission,
                                  'audio'
                                )
                              }
                            >
                              <td className="studyLink">
                                {submission.studyId ||
                                  '—'}
                              </td>

                              <td>
                                {submission.language ||
                                  '—'}
                              </td>

                              <td>
                                {submission.durationSeconds ??
                                  0}
                                s
                              </td>

                              <td className="summaryCell">
                                {submission.transcript ||
                                  'No transcript'}
                              </td>

                              <td
                                onClick={(
                                  event
                                ) =>
                                  event.stopPropagation()
                                }
                              >
                                <div className="audioCell">
                                  <button
                                    type="button"
                                    className={
                                      submission.audioUrl
                                        ? 'miniPlay available'
                                        : 'miniPlay'
                                    }
                                    disabled={
                                      !submission.audioUrl
                                    }
                                    onClick={() =>
                                      playRecording(
                                        submission
                                      )
                                    }
                                    title={
                                      submission.audioUrl
                                        ? 'Play recording'
                                        : 'Audio unavailable'
                                    }
                                  >
                                    <Play
                                      size={
                                        12
                                      }
                                    />
                                  </button>

                                  <span>
                                    {formatDuration(
                                      submission.durationSeconds
                                    )}
                                  </span>
                                </div>
                              </td>

                              <td>
                                <span
                                  className={`statusChip ${queueKey(
                                    submission
                                  )}`}
                                >
                                  {queueLabel(
                                    submission
                                  )}
                                </span>
                              </td>

                              <td className="dateCell">
                                {formatDate(
                                  submission.reviewedAt ||
                                    submission.createdAt
                                )}
                              </td>

                              <td
                                className="actionsCol"
                                onClick={(
                                  event
                                ) =>
                                  event.stopPropagation()
                                }
                              >
                                <button
                                  type="button"
                                  className="rowAction"
                                  onClick={() =>
                                    openSubmission(
                                      submission,
                                      queueKey(
                                        submission
                                      ) ===
                                        'reviewed'
                                        ? 'audio'
                                        : 'review'
                                    )
                                  }
                                >
                                  {queueKey(
                                    submission
                                  ) ===
                                  'reviewed'
                                    ? 'View'
                                    : 'Review'}
                                </button>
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
                  {
                    visibleSubmissions.length
                  }{' '}
                  {visibleSubmissions.length ===
                  1
                    ? 'submission'
                    : 'submissions'}
                </div>
              </>
            )}
          </div>

          <aside className="detailsPanel">
            {!selectedSubmission ? (
              <div className="detailsEmpty">
                Select a submission to
                review its details.
              </div>
            ) : (
              <>
                <div className="detailsHeader">
                  <div>
                    <p className="sectionEyebrow">
                      Submission Details
                    </p>

                    <h2>
                      {selectedSubmission.studyId ||
                        'Untitled submission'}
                    </h2>
                  </div>

                </div>

                <div className="detailSummary">
                  <div>
                    <span>
                      Language
                    </span>

                    <strong>
                      {selectedSubmission.language ||
                        '—'}
                    </strong>
                  </div>

                  <div>
                    <span>
                      Duration
                    </span>

                    <strong>
                      {selectedSubmission.durationSeconds ??
                        0}{' '}
                      sec
                    </strong>
                  </div>

                  <div>
                    <span>
                      Recorded
                    </span>

                    <strong>
                      {formatDate(
                        selectedSubmission.createdAt
                      )}
                    </strong>
                  </div>

                  <div>
                    <span>
                      Status
                    </span>

                    <strong>
                      {queueLabel(
                        selectedSubmission
                      )}
                    </strong>
                  </div>
                </div>

                <div className="detailTabs">
                  <button
                    type="button"
                    className={
                      panelTab === 'audio'
                        ? 'detailTab active'
                        : 'detailTab'
                    }
                    onClick={() =>
                      setPanelTab('audio')
                    }
                  >
                    Audio & Transcript
                  </button>

                  <button
                    type="button"
                    className={
                      panelTab === 'review'
                        ? 'detailTab active'
                        : 'detailTab'
                    }
                    onClick={() =>
                      setPanelTab('review')
                    }
                  >
                    Review
                  </button>

                  <button
                    type="button"
                    className={
                      panelTab ===
                      'metadata'
                        ? 'detailTab active'
                        : 'detailTab'
                    }
                    onClick={() =>
                      setPanelTab(
                        'metadata'
                      )
                    }
                  >
                    Metadata
                  </button>
                </div>

                <div className="detailBody">
                  {panelTab === 'audio' && (
                    <>
                      <div className="subsectionHeader">
                        <strong>
                          Audio Recording
                        </strong>

                        <span>
                          {formatDuration(
                            selectedSubmission.durationSeconds
                          )}
                        </span>
                      </div>

                      {selectedSubmission.audioUrl ? (
                        <audio
                          className="nativeAudio"
                          controls
                          src={
                            selectedSubmission.audioUrl
                          }
                        >
                          Your browser does
                          not support audio
                          playback.
                        </audio>
                      ) : (
                        <div className="audioMissing">
                          Audio is not
                          available for this
                          submission.
                        </div>
                      )}

                      <div className="transcriptBlock">
                        <div className="subsectionHeader">
                          <strong>
                            Transcript
                          </strong>
                        </div>

                        <p>
                          {selectedSubmission.transcript ||
                            'No transcript available.'}
                        </p>
                      </div>

                      {selectedSubmission.correctedTranscript && (
                        <div className="transcriptBlock corrected">
                          <div className="subsectionHeader">
                            <strong>
                              Corrected
                              Transcript
                            </strong>
                          </div>

                          <p>
                            {
                              selectedSubmission.correctedTranscript
                            }
                          </p>
                        </div>
                      )}
                    </>
                  )}

                  {panelTab === 'review' && (
                    <div className="reviewEditor">
                      <label>
                        Corrected transcript
                      </label>

                      <textarea
                        rows="7"
                        value={
                          correctedTranscript
                        }
                        onChange={(event) =>
                          setCorrectedTranscript(
                            event.target
                              .value
                          )
                        }
                      />

                      <label>
                        Transcription quality
                      </label>

                      <div className="qualityGrid">
                        <button
                          type="button"
                          className={
                            reviewResult ===
                            'correct'
                              ? 'qualityOption active'
                              : 'qualityOption'
                          }
                          onClick={() =>
                            setReviewResult(
                              'correct'
                            )
                          }
                        >
                          <Check
                            size={16}
                          />

                          <span>
                            <strong>
                              Accurate
                            </strong>

                            <small>
                              No significant
                              errors
                            </small>
                          </span>
                        </button>

                        <button
                          type="button"
                          className={
                            reviewResult ===
                            'partial'
                              ? 'qualityOption active'
                              : 'qualityOption'
                          }
                          onClick={() =>
                            setReviewResult(
                              'partial'
                            )
                          }
                        >
                          <span className="qualityDot" />

                          <span>
                            <strong>
                              Minor Errors
                            </strong>

                            <small>
                              Overall meaning
                              is correct
                            </small>
                          </span>
                        </button>

                        <button
                          type="button"
                          className={
                            reviewResult ===
                            'incorrect'
                              ? 'qualityOption active'
                              : 'qualityOption'
                          }
                          onClick={() =>
                            setReviewResult(
                              'incorrect'
                            )
                          }
                        >
                          <span className="qualityDot" />

                          <span>
                            <strong>
                              Major Errors
                            </strong>

                            <small>
                              Inaccurate or
                              incomplete
                            </small>
                          </span>
                        </button>
                      </div>

                      <label>
                        Reviewer notes
                      </label>

                      <textarea
                        rows="5"
                        placeholder="Add notes about transcript quality or the recording..."
                        value={notes}
                        onChange={(event) =>
                          setNotes(
                            event.target.value
                          )
                        }
                      />

                      {formError && (
                        <div className="formError">
                          {formError}
                        </div>
                      )}

                      <button
                        className="primaryButton"
                        type="button"
                        onClick={
                          saveReview
                        }
                        disabled={saving}
                      >
                        <Check
                          size={17}
                        />

                        {saving
                          ? 'Saving...'
                          : 'Save Review'}
                      </button>
                    </div>
                  )}

                  {panelTab ===
                    'metadata' && (
                    <div className="metadataList">
                      <div>
                        <span>
                          Firestore
                          document
                        </span>

                        <code>
                          {
                            selectedSubmission.id
                          }
                        </code>
                      </div>

                      <div>
                        <span>
                          Recording ID
                        </span>

                        <code>
                          {selectedSubmission.recordingId ||
                            '—'}
                        </code>
                      </div>

                      <div>
                        <span>
                          Created
                        </span>

                        <strong>
                          {formatDate(
                            selectedSubmission.createdAt
                          )}
                        </strong>
                      </div>

                      <div>
                        <span>
                          Reviewed
                        </span>

                        <strong>
                          {formatDate(
                            selectedSubmission.reviewedAt
                          )}
                        </strong>
                      </div>
                    </div>
                  )}
                </div>

                <div className="quickActions">
                  <span>
                    Quick Actions
                  </span>

                  <div className="quickActionRow">
                    <button
                      className="primaryAction"
                      type="button"
                      onClick={() =>
                        setPanelTab(
                          'review'
                        )
                      }
                    >
                      <ClipboardCheck
                        size={17}
                      />
                      Review
                    </button>

                    <button
                      className={
                        selectedSubmission.flagged
                          ? 'secondaryAction flagged'
                          : 'secondaryAction'
                      }
                      type="button"
                      onClick={
                        toggleFlag
                      }
                    >
                      <Flag
                        size={17}
                      />

                      {selectedSubmission.flagged
                        ? 'Unflag'
                        : 'Flag'}
                    </button>
                  </div>
                </div>
              </>
            )}
          </aside>
        </section>
      </main>

      {toast && (
        <div className="toast">
          {toast}
        </div>
      )}
    </div>
  );
}

export default App;