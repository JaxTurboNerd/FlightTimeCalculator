//
//  ContentView.swift
//  FlightTimeCalculator
//
//  Created by Gregory Boyd on 10/20/24.
//

import SwiftUI

struct ContentView: View {
    @State private var timeInput = ""
    @FocusState private var isFocused: Bool
    //This owns the observed model:
    @State private var flightTime = FlightTimesViewModel()

    var body: some View {
        //Z stack with background styling:
        ZStack {
            BackgroundView()//applies background styling
            VStack(spacing: 40){
                TimeInputView(timeInput: $timeInput, isFocused: $isFocused)
                FlightTimeView(flightTimes: flightTime)
                ButtonView(timeInput: $timeInput, isFocused: $isFocused, flightTimes: flightTime)
            }.padding()
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("Clear") { timeInput = "" }
                Spacer()
                Button("Done") { isFocused = false }
            }
        }
        .onTapGesture {
            isFocused = false
        }
    }
}

struct BackgroundView: View {

    var body: some View {
        Color("lightGrey")//custom color with dark mode support
            .ignoresSafeArea(.all)
    }
}

#Preview {
    ContentView()
}
