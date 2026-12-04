import { Card, CardContent, CardHeader, CardTitle } from "../../../components/ui/card";

// Maps the backend ComfortDto.status (personalization-based) to display styling.
const STATUS_MAP = {
  IDEAL_COMFORT: { text: "Ideal Comfort", badge: "#dcfce7", star: "text-green-500", bar: "#22c55e" },
  COMFORTABLE:   { text: "Comfortable",   badge: "#dcfce7", star: "text-green-500", bar: "#22c55e" },
  ADJUSTING:     { text: "Adjusting",     badge: "#dbeafe", star: "text-blue-500",  bar: "#3b82f6" },
  UNSTABLE:      { text: "Unstable",      badge: "#ffedd5", star: "text-orange-500", bar: "#f97316" },
  DISCOMFORT:    { text: "Discomfort",    badge: "#fee2e2", star: "text-red-500",   bar: "#ef4444" },
  INACTIVE:      { text: "Inactive",      badge: "#f1f5f9", star: "text-gray-400",  bar: "#94a3b8" },
  UNKNOWN:       { text: "No Data",       badge: "#f1f5f9", star: "text-gray-400",  bar: "#94a3b8" },
};

// Fallback styling derived from the 0–5 score when no status string is present.
function statusFromScore(score) {
  if (score >= 4) return STATUS_MAP.COMFORTABLE;
  if (score >= 3) return STATUS_MAP.ADJUSTING;
  if (score >= 2) return STATUS_MAP.UNSTABLE;
  return STATUS_MAP.DISCOMFORT;
}

export default function OverallComfortRatingCard({ data }) {

  if (!data) {
    return (
      <Card className="shadow-sm rounded-none">
        <CardHeader>
          <CardTitle>Overall Comfort</CardTitle>
        </CardHeader>
        <CardContent>No data available</CardContent>
      </Card>
    );
  }

  // ✅ Safe parsing (backend ComfortDto: comfortScore 0–5, comfortIndex 0–1)
  const avgScoreRaw = Number(data?.comfortScore);
  const avgIndexRaw = Number(data?.comfortIndex);
  const avgScore = isNaN(avgScoreRaw) ? 0 : avgScoreRaw;
  const avgIndex = isNaN(avgIndexRaw) ? 0 : avgIndexRaw;
  const safeScore = Math.max(0, Math.min(5, avgScore));

  const rawStatus = (data?.status || "").toUpperCase();
  const isInactive = rawStatus === "INACTIVE" || rawStatus === "UNKNOWN";

  // Prefer the backend status; fall back to score-derived styling.
  const status = STATUS_MAP[rawStatus] || statusFromScore(safeScore);

  const stars = isInactive ? 0 : Math.round(safeScore);
  const emptyStars = Math.max(0, 5 - stars);
  const indexPercent = isInactive ? 0 : Math.max(0, avgIndex) * 100;

  return (
    <Card className="shadow-sm hover:shadow-md transition rounded-none">
      <CardHeader>
        <CardTitle className="flex justify-between items-center">
          Overall Comfort
          <span
            className="text-xs px-2 py-1 rounded font-medium"
            style={{ backgroundColor: status.badge, color: "#000" }}
          >
            {status.text}
          </span>
        </CardTitle>
      </CardHeader>

      <CardContent className="space-y-5">

        {isInactive ? (
          <div className="py-6 text-center text-sm text-muted-foreground">
            No comfort data available yet. Overall comfort appears once seats
            have telemetry and personalization data.
          </div>
        ) : (
          <>
            {/* Score + Stars */}
            <div className="flex items-center justify-between">
              <div>
                <div className="text-4xl font-bold">{safeScore.toFixed(1)}</div>
                <div className="flex justify-between text-xs mb-1">Comfort Score</div>
              </div>

              <div className={`text-2xl ${status.star}`}>
                {"★".repeat(stars)}
                <span className="text-gray-300">{"★".repeat(emptyStars)}</span>
              </div>
            </div>

            {/* Comfort Index */}
            <div>
              <div className="flex justify-between text-xs mb-1">
                <span>Comfort Index</span>
                <span>{indexPercent.toFixed(0)}%</span>
              </div>

              <div className="w-full bg-gray-200 rounded-full h-2 overflow-hidden">
                <div
                  className="h-2 rounded-full transition-all duration-700"
                  style={{
                    width: `${Math.max(indexPercent, 5)}%`,
                    backgroundColor: status.bar,
                  }}
                />
              </div>
            </div>

            {/* Latest Score */}
            <div className="flex justify-between text-sm text-muted-foreground">
              <span>Latest Score</span>
              <span className="font-semibold text-foreground">
                {safeScore.toFixed(1)}
              </span>
            </div>
          </>
        )}

      </CardContent>
    </Card>
  );
}
