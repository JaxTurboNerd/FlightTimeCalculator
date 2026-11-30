//
//  TimeInputView.swift
//  FlightTimeCalculator
//
//  Created by Gregory Boyd on 10/24/24.
//

import SwiftUI

struct TimeInputView: View {
    @Binding var timeInput: String
    @FocusState.Binding var isFocused: Bool

    var body: some View {
        HStack{
            Text("Flight Time: ")
                .foregroundStyle(Color("textColor"))
                .font(.title) //may need to adjust to slightly smaller font
            TextField(" 0.0", text: $timeInput)
                .textFieldStyle(.roundedBorder)
                .frame(width: 70, height: 25)
                .foregroundStyle(Color("textColor"))
                .keyboardType(.decimalPad)
                .focused($isFocused)
                .accessibilityLabel("Flight time")
                .onChange(of: timeInput) { _, newValue in
                    let sanitized = sanitize(newValue)
                    if sanitized != newValue {
                        timeInput = sanitized
                    }
                }
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard, content: {
                        Button("Clear") { timeInput = "" }
                        Spacer()
                        Button("Done") { isFocused = false }
                    })
                }
            Image(systemName: "airplane")
                .font(.title2)
                .accessibilityHidden(true)
        }
    }

    /// Allows at most two whole-number digits, a single decimal point,
    /// and one digit after the decimal point (e.g. "99.9").
    private func sanitize(_ input: String) -> String {
        var result = ""
        var hasDecimalPoint = false
        var decimalDigits = 0

        for character in input {
            if character == "." {
                guard !hasDecimalPoint else { continue }
                hasDecimalPoint = true
                result.append(character)
            } else if character.isNumber {
                if hasDecimalPoint {
                    guard decimalDigits < 1 else { continue }
                    decimalDigits += 1
                } else {
                    guard result.count < 2 else { continue }
                }
                result.append(character)
            }
            if result.count == 4 { break }
        }
        return result
    }
}

#Preview {
    TimeInputView(timeInput: .constant("0.0"), isFocused: FocusState<Bool>().projectedValue)
}
