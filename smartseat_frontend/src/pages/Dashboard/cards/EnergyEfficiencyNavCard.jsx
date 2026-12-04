import { Zap } from "lucide-react";
import QuickNavCard from "./QuickNavCard";

export default function EnergyEfficiencyNavCard({ onClick }) {
  return (
    <QuickNavCard
      icon={Zap}
      label="Energy Efficiency"
      subtitle="Panel"
      bg="green-600"
      onClick={onClick}
    />
  );
}
