import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/widgets/stage_pdf.dart';

void main() {
  test('whole pages', () {
    int turn(int at, int by) => stagePdfTurn(at, by, pages: 3, half: false);
    expect(turn(0, 1), 2);
    expect(turn(2, 1), 4);
    expect(turn(4, 1), 4); // the end
    expect(turn(4, -1), 2);
    expect(turn(0, -1), 0);
    // Between two pages, back shows the one that was half there.
    expect(turn(3, -1), 2);
    expect(turn(3, 1), 4);
  });

  test('half pages: the next page comes in from above', () {
    int turn(int at, int by) => stagePdfTurn(at, by, pages: 3, half: true);
    expect([0, 1, 2, 3, 4].map((a) => turn(a, 1)), [1, 2, 3, 4, 4]);
    expect(turn(1, -1), 0);
  });

  test('sideways: every half of every page', () {
    expect(stagePdfTurnWide(4, 1, pages: 3), 5);
    expect(stagePdfTurnWide(5, 1, pages: 3), 5);
    expect(stagePdfTurnWide(0, -1, pages: 3), 0);
    expect(stagePdfTurn(0, 1, pages: 0, half: true), 0);
  });

  test('taps at the edges turn, in the middle they show the controls', () {
    expect(stageTap(0.1), StagePedalAction.back);
    expect(stageTap(0.9), StagePedalAction.forward);
    expect(stageTap(0.5), StagePedalAction.none);
  });
}
