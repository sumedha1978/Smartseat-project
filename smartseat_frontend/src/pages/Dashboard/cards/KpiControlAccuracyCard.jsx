import MiniKpiCard from "./MiniKpiCard";
import { Gauge } from "lucide-react";

export default function KpiControlAccuracyCard() {
  return (
    <MiniKpiCard
      title="Control Accuracy"
      value="98.7%"
      icon={Gauge}
      iconColorClass="text-green-600"
      bg="green-950"
    />
  );
}
