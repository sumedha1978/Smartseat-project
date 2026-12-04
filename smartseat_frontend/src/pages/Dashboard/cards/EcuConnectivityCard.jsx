import { Card, CardContent, CardHeader, CardTitle } from "../../../components/ui/card";
import { Badge } from "../../../components/ui/badge";
import { Radio, CheckCircle2, XCircle } from "lucide-react";

export default function EcuConnectivityCard({ seatData, onClick }) {
  if (!seatData) {
    return (
      <Card className="rounded-2xl">
        <CardHeader className="pb-3">
          <CardTitle className="text-sm flex items-center gap-2">
            <Radio className="h-4 w-4 text-primary-600" />
            Seat ECU Connectivity
          </CardTitle>
        </CardHeader>
        <CardContent>
          <p className="text-sm text-muted-foreground">Loading...</p>
        </CardContent>
      </Card>
    );
  }

  const ecuItems = [
    {
      name: "HW1",
      status: seatData.hw1Status === "1" ? "online" : "offline",
      connected: seatData.hw1Status === "1",
    },
    {
      name: "HW2",
      status: seatData.hw2Status === "1" ? "online" : "offline",
      connected: seatData.hw2Status === "1",
    },
  ];

  return (
    <Card
      onClick={onClick}
      className="cursor-pointer rounded-2xl hover:shadow-lg"
    >
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Radio className="h-4 w-4 text-primary-600" />
          Seat ECU Connectivity
        </CardTitle>
      </CardHeader>

<CardContent className="space-y-2">
  {ecuItems.map((ecu, idx) => (
    <div key={idx} className="flex items-center gap-2 py-1">

      <div className="relative flex items-center">
        {ecu.status === "online" ? (
          <>
            <CheckCircle2 className="h-4 w-4 text-green-600" />
            <span className="absolute -right-1 -top-1 h-2 w-2 rounded-full bg-green-500 animate-pulse"></span>
          </>
        ) : (
          <>
            <XCircle className="h-4 w-4 text-red-600" />
            <span className="absolute -right-1 -top-1 h-2 w-2 rounded-full bg-red-500 animate-pulse"></span>
          </>
        )}
      </div>

      <span className="text-xs flex-1">{ecu.name}</span>

      <Badge
        variant="outline"
        className={`text-[10px] px-2 py-0 ${
          ecu.connected
            ? "text-green-600 border-green-600"
            : "text-red-600 border-red-600"
        }`}
      >
        {ecu.connected ? "Connected" : "Disconnected"}
      </Badge>
    </div>
  ))}
</CardContent>
    </Card>
  );
}