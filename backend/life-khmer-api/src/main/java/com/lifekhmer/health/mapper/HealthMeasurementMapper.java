package com.lifekhmer.health.mapper;

import com.lifekhmer.health.dto.request.MeasurementRequest;
import com.lifekhmer.health.dto.response.MeasurementResponse;
import com.lifekhmer.health.entity.HealthMeasurement;
import org.springframework.stereotype.Component;

@Component
public class HealthMeasurementMapper {

    public MeasurementResponse response(HealthMeasurement measurement) {
        return new MeasurementResponse(
                measurement.getId(),
                measurement.getFamilyMember() == null ? null : measurement.getFamilyMember().getId(),
                measurement.getMeasurementType(),
                measurement.getValue(),
                measurement.getSecondaryValue(),
                measurement.getUnit(),
                measurement.getRecordedAt(),
                measurement.getNotes(),
                measurement.getCreatedAt(),
                measurement.getUpdatedAt()
        );
    }

    public void apply(HealthMeasurement measurement, MeasurementRequest request) {
        measurement.setMeasurementType(request.measurementType());
        measurement.setValue(request.value());
        measurement.setSecondaryValue(request.secondaryValue());
        measurement.setUnit(request.unit().trim().toLowerCase());
        measurement.setRecordedAt(request.recordedAt());
        measurement.setNotes(request.notes());
    }
}
