# CI-resultat

- Commit: f6c0240eb172b6b82ae31933a5d228997347079d
- Branch: haiku-och-alder
- xcodebuild exit status: 0

## Kompileringsfel
2026-12-14 12:00:43.632 appintentsmetadataprocessor[1994:14927] warning: Metadata extraction skipped. No AppIntents.framework dependency found.
2026-12-14 12:00:43.985 appintentsmetadataprocessor[1998:14958] warning: Metadata extraction skipped. No AppIntents.framework dependency found.

## Tester
Test Case '-[BestieTests.AgeGroupTests testAgeHeaderIsSentAsCode]' passed (0.008 seconds).
Test Case '-[BestieTests.AgeGroupTests testAgeStoreSavesOnlyTheGroup]' passed (0.005 seconds).
Test Case '-[BestieTests.AgeGroupTests testAppleAgeRange]' passed (0.001 seconds).
Test Case '-[BestieTests.AgeGroupTests testBirthYearUsesYoungestPossibleAge]' passed (0.001 seconds).
Test Case '-[BestieTests.AgeGroupTests testBrisIsFirstForMinorsAndHiddenForAdults]' passed (0.002 seconds).
Test Case '-[BestieTests.AgeGroupTests testCodesMatchServer]' passed (0.001 seconds).
Test Case '-[BestieTests.AgeGroupTests testContentIsFilteredByAge]' passed (0.006 seconds).
Test Case '-[BestieTests.AgeGroupTests testFeelingBadContentLoads]' passed (0.002 seconds).
Test Case '-[BestieTests.AgeGroupTests testFeelingBadIsOfferedForHeavyPatterns]' passed (0.001 seconds).
Test Case '-[BestieTests.AgeGroupTests testPermissions]' passed (0.001 seconds).
Test Case '-[BestieTests.AgeGroupTests testReportContainsOnlyTheAIReply]' passed (0.002 seconds).
Test Case '-[BestieTests.AgeGroupTests testUnreviewedScenariosCanBeHidden]' passed (0.002 seconds).
	 Executed 12 tests, with 0 failures (0 unexpected) in 0.032 (0.723) seconds
Test Case '-[BestieTests.ChatServiceTests testBundledPersonasMatchServer]' passed (0.535 seconds).
Test Case '-[BestieTests.ChatServiceTests testConfigParsing]' passed (0.001 seconds).
Test Case '-[BestieTests.ChatServiceTests testConfigRejectsPlaceholdersAndHttp]' passed (0.004 seconds).
Test Case '-[BestieTests.ChatServiceTests testDecodesDraftReview]' passed (0.003 seconds).
Test Case '-[BestieTests.ChatServiceTests testDecodesServerResponses]' passed (0.009 seconds).
Test Case '-[BestieTests.ChatServiceTests testJudgePayloadHasClockAndTrimmedDraft]' passed (0.002 seconds).
Test Case '-[BestieTests.ChatServiceTests testJudgePayloadIsCappedAtServerLimit]' passed (0.001 seconds).
Test Case '-[BestieTests.ChatServiceTests testJudgeRequestGoesToJudgePath]' passed (0.004 seconds).
Test Case '-[BestieTests.ChatServiceTests testRequestHasTokenAndJSONBody]' passed (0.005 seconds).
	 Executed 9 tests, with 0 failures (0 unexpected) in 0.565 (1.020) seconds
Test Case '-[BestieTests.ChatSessionTests testBlankMessageIsIgnored]' passed (0.001 seconds).
Test Case '-[BestieTests.ChatSessionTests testCoachCommentsAreNotSentToServer]' passed (0.001 seconds).
Test Case '-[BestieTests.ChatSessionTests testEmptyRepliesMeansLeftOnRead]' passed (0.001 seconds).
Test Case '-[BestieTests.ChatSessionTests testEndedFlagEndsChat]' passed (0.001 seconds).
Test Case '-[BestieTests.ChatSessionTests testFailureRemovesMessageAndShowsError]' passed (0.077 seconds).
Test Case '-[BestieTests.ChatSessionTests testMessageLimit]' passed (0.003 seconds).
Test Case '-[BestieTests.ChatSessionTests testSendAddsHerMessageCoachAndReplies]' passed (0.002 seconds).
Test Case '-[BestieTests.ChatSessionTests testSeriousEndsChatWithoutReplies]' passed (0.001 seconds).
Test Case '-[BestieTests.ChatSessionTests testSummaryLoadsOnce]' passed (0.002 seconds).
	 Executed 9 tests, with 0 failures (0 unexpected) in 0.089 (0.309) seconds
Test Case '-[BestieTests.ContentTests testAllContentFilesLoadWithoutProblems]' passed (0.002 seconds).
Test Case '-[BestieTests.ContentTests testDailyPickerIsStableWithinADayAndChangesNextDay]' passed (0.001 seconds).
Test Case '-[BestieTests.ContentTests testFavoritesPersist]' passed (0.006 seconds).
Test Case '-[BestieTests.ContentTests testMissingFieldGivesSwedishMessage]' passed (0.307 seconds).
Test Case '-[BestieTests.ContentTests testSeriousNoteDefaultsToUMO]' passed (0.001 seconds).
Test Case '-[BestieTests.ContentTests testTranslationSearchIgnoresCaseAndDiacritics]' passed (0.168 seconds).
Test Case '-[BestieTests.ContentTests testValidatorFindsDuplicateIDsAndUnknownCategory]' passed (0.001 seconds).
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.487 (0.491) seconds
Test Case '-[BestieTests.ContextStoreTests testContextPersistsAndForgetAllClears]' passed (0.027 seconds).
Test Case '-[BestieTests.ContextStoreTests testEmptyContextIsNotSent]' passed (0.003 seconds).
Test Case '-[BestieTests.ContextStoreTests testHeRepliedUpdatesContext]' passed (0.007 seconds).
Test Case '-[BestieTests.ContextStoreTests testJudgePayloadIncludesContextAndPatternButNoNames]' passed (0.012 seconds).
Test Case '-[BestieTests.ContextStoreTests testLogIsPrunedAfterRetention]' passed (0.009 seconds).
Test Case '-[BestieTests.ContextStoreTests testNoPatternWithoutHistory]' passed (0.006 seconds).
Test Case '-[BestieTests.ContextStoreTests testNoteIsCapped]' passed (0.006 seconds).
Test Case '-[BestieTests.ContextStoreTests testPatternCountsRecentDraftsAndTones]' passed (0.007 seconds).
	 Executed 8 tests, with 0 failures (0 unexpected) in 0.077 (0.234) seconds
Test Case '-[BestieTests.FlagGameTests testBundledDeckHasAboutFortyCardsAndBothColors]' passed (0.002 seconds).
Test Case '-[BestieTests.FlagGameTests testRoundHasTenUniqueCards]' passed (0.003 seconds).
Test Case '-[BestieTests.FlagGameTests testScoringAndFinish]' passed (0.002 seconds).
Test Case '-[BestieTests.FlagGameTests testSmallDeckUsesAllCards]' passed (0.001 seconds).
Test Case '-[BestieTests.FlagGameTests testSummaryCoversAllScores]' passed (0.001 seconds).
	 Executed 5 tests, with 0 failures (0 unexpected) in 0.008 (0.123) seconds
Test Case '-[BestieTests.MessageJudgeTests testAccusingIgnoresCaseDiacriticsAndSpacing]' passed (0.003 seconds).
Test Case '-[BestieTests.MessageJudgeTests testAccusingPhrase]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testAccusingUsesAccusingTexts]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testBundledJudgeTextsHaveAnswersForEveryRule]' passed (0.002 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEmptyDraftGivesNoVerdict]' passed (0.000 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEmptyListFallsBack]' passed (0.151 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEncouragingOnlyWhenNothingElseMatches]' passed (0.002 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEncouragingPicksFromList]' passed (0.014 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEncouragingVaries]' passed (0.003 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLateNightBoundaries]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLengthBoundary]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLengthCountsCharactersNotBytes]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLengthIgnoresSurroundingWhitespace]' passed (0.841 seconds).
Test Case '-[BestieTests.MessageJudgeTests testMarksMustBeInARow]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testOtherAccusingPhrases]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testPriorityOrder]' passed (0.002 seconds).
Test Case '-[BestieTests.MessageJudgeTests testThreeMarksIsFineFourIsNot]' passed (0.001 seconds).
	 Executed 17 tests, with 0 failures (0 unexpected) in 1.024 (1.321) seconds
	 Executed 67 tests, with 0 failures (0 unexpected) in 2.281 (4.664) seconds
	 Executed 67 tests, with 0 failures (0 unexpected) in 2.281 (4.666) seconds

## Slutet av loggen
Test Case '-[BestieTests.MessageJudgeTests testEmptyListFallsBack]' started.
Test Case '-[BestieTests.MessageJudgeTests testEmptyListFallsBack]' passed (0.151 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEncouragingOnlyWhenNothingElseMatches]' started.
Test Case '-[BestieTests.MessageJudgeTests testEncouragingOnlyWhenNothingElseMatches]' passed (0.002 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEncouragingPicksFromList]' started.
Test Case '-[BestieTests.MessageJudgeTests testEncouragingPicksFromList]' passed (0.014 seconds).
Test Case '-[BestieTests.MessageJudgeTests testEncouragingVaries]' started.
Test Case '-[BestieTests.MessageJudgeTests testEncouragingVaries]' passed (0.003 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLateNightBoundaries]' started.
Test Case '-[BestieTests.MessageJudgeTests testLateNightBoundaries]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLengthBoundary]' started.
Test Case '-[BestieTests.MessageJudgeTests testLengthBoundary]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLengthCountsCharactersNotBytes]' started.
Test Case '-[BestieTests.MessageJudgeTests testLengthCountsCharactersNotBytes]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testLengthIgnoresSurroundingWhitespace]' started.
Test Case '-[BestieTests.MessageJudgeTests testLengthIgnoresSurroundingWhitespace]' passed (0.841 seconds).
Test Case '-[BestieTests.MessageJudgeTests testMarksMustBeInARow]' started.
Test Case '-[BestieTests.MessageJudgeTests testMarksMustBeInARow]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testOtherAccusingPhrases]' started.
Test Case '-[BestieTests.MessageJudgeTests testOtherAccusingPhrases]' passed (0.001 seconds).
Test Case '-[BestieTests.MessageJudgeTests testPriorityOrder]' started.
Test Case '-[BestieTests.MessageJudgeTests testPriorityOrder]' passed (0.002 seconds).
Test Case '-[BestieTests.MessageJudgeTests testThreeMarksIsFineFourIsNot]' started.
Test Case '-[BestieTests.MessageJudgeTests testThreeMarksIsFineFourIsNot]' passed (0.001 seconds).
Test Suite 'MessageJudgeTests' passed at 2026-12-14 12:02:08.021.
	 Executed 17 tests, with 0 failures (0 unexpected) in 1.024 (1.321) seconds
Test Suite 'BestieTests.xctest' passed at 2026-12-14 12:02:08.120.
	 Executed 67 tests, with 0 failures (0 unexpected) in 2.281 (4.664) seconds
Test Suite 'All tests' passed at 2026-12-14 12:02:08.120.
	 Executed 67 tests, with 0 failures (0 unexpected) in 2.281 (4.666) seconds
2026-12-14 12:02:09.193 xcodebuild[1383:12840] [MT] IDETestOperationsObserverDebug: 84.987 elapsed -- Testing started completed.
2026-12-14 12:02:09.193 xcodebuild[1383:12840] [MT] IDETestOperationsObserverDebug: 0.000 sec, +0.000 sec -- start
2026-12-14 12:02:09.193 xcodebuild[1383:12840] [MT] IDETestOperationsObserverDebug: 84.987 sec, +84.987 sec -- end

Test session results, code coverage, and logs:
	/Users/runner/work/bestie/bestie/ci-out/Result.xcresult

** TEST SUCCEEDED **

Testing started
