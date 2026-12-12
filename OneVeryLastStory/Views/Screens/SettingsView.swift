import SwiftUI

/// The daily reminder (a switch, and its
/// time; changes schedule it at once), and
/// how many suggested actions a turn shows.
struct SettingsView: View {
  @AppStorage private var isOn: Bool
  @AppStorage private var minutes: Int
  @AppStorage private var suggestions: Int
  @Environment(\.now)
  private var now

  let notifier: any Notifier

  init(
    notifier: any Notifier,
    defaults: UserDefaults
  ) {
    self.notifier = notifier
    _isOn = AppStorage(
      wrappedValue: false,
      Reminder.onKey,
      store: defaults
    )
    _minutes = AppStorage(
      wrappedValue: Reminder.defaultMinutes,
      Reminder.minutesKey,
      store: defaults
    )
    _suggestions = AppStorage(
      wrappedValue: Suggestions.standard,
      Suggestions.key,
      store: defaults
    )
  }

  var body: some View {
    Form {
      Section {
        Toggle("Daily reminder", isOn: $isOn)
        if isOn {
          DatePicker(
            "Time",
            selection: time,
            displayedComponents:
              .hourAndMinute
          )
          .datePickerStyle(.wheel)
        }
      } footer: {
        Text("""
          A notification each day at this \
          time.
          """)
      }
      ideas
    }
    .navigationTitle("Settings")
    .onChange(of: reminder) {
      schedule()
    }
  }

  /// How many suggested actions a turn
  /// shows.
  private var ideas: some View {
    Section {
      Picker(
        "Suggested actions",
        selection: $suggestions
      ) {
        Text("Off").tag(0)
        ForEach(
          1...Suggestions.most, id: \.self
        ) {
          Text($0, format: .number).tag($0)
        }
      }
    } footer: {
      Text("""
        Ideas for your next turn: tap one \
        to play it, or touch and hold to \
        edit it first. You can always type \
        your own.
        """)
    }
  }

  private var reminder: Reminder {
    Reminder(isOn: isOn, minutes: minutes)
  }

  /// The time picker's value.
  private var time: Binding<Date> {
    Binding {
      Reminder.date(
        minutes: minutes,
        on: now
      )
    } set: {
      minutes = Reminder.minutes(of: $0)
    }
  }

  private func schedule() {
    Task {
      await reminder.apply(to: notifier)
    }
  }
}
