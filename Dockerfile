FROM ghcr.io/cirruslabs/flutter:3.44.6

WORKDIR /workspace
COPY . .

CMD ["bash", "-lc", "flutter pub get && dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test && flutter build apk --release"]

