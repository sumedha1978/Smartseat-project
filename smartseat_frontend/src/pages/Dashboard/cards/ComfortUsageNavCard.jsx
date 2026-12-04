import { ThermometerSun } from "lucide-react";
import QuickNavCard from "./QuickNavCard";

export default function ComfortUsageNavCard({ onClick }) {
  return (
    <QuickNavCard
      icon={ThermometerSun}
      label="Comfort & Usage"
      subtitle="Analytics"
      bg="orange-600"
      onClick={onClick}
    />
  );
}
